## Data Cleanup

MySaaS keeps an account's data in the database for a few days after the user requests deletion, then a dedicated drainer job walks across every configured table and removes the remaining rows and foreign keys. The drainer can also delete stale accounts automatically through `:account_auto_delete`, so it keeps storage lean without manual intervention.

- [1. Getting started](#1-getting-started)
- [2. Custom Dataset Functions](#2-custom-dataset-functions)
- [3. Unlink Records](#3-unlink-records)
- [4. Batch Size](#4-batch-size)
- [5. Disable Constraints Per Step](#5-disable-constraints-per-step)
- [6. Accounts Auto-Deletion](#6-accounts-auto-deletion)
- [7. After Draining Hook](#7-after-draining-hook)

### 1. Getting started

If your repository is not in `~/my.saas`, replace that path with your local project path.

1. Tune the global retention window in your `MySaaSFile` (or another initializer) so that `:days_to_keep` matches how long you must keep deleted records:

```ruby
BlackStack::Drainer.set(
	days_to_keep: 30 # keep a recovery window before hard deleting
)
```

2. Register the tables you need to clear with `:steps`.

```ruby
BlackStack::Drainer.add_steps([
	{ table: :movement, action: :delete },
	{ table: :invoice, action: :delete },
	{ table: :subscription, action: :delete }
])
```

3. Start the drainer script (`p/drainer.rb`) or a scheduler so the loop in `BlackStack::Drainer.run` enforces the policy and prunes data once the retention window expires.

```
cd ~/my.saas/p
export RUBYLIB=~/my.saas
ruby drainer.rb
```

### 2. Custom DataSet Functions

Complex joins can be handled with `:dataset_function` just like the `invoice_item` step shown here:

```ruby
BlackStack::Drainer.add_steps([
	{
		table: :invoice_item,
		action: :delete,
		dataset_function: lambda { |id_account|
			DB[:invoice_item]
				.join(:invoice, id: :id_invoice)
				.where(Sequel[:invoice][:id_account] => id_account)
		}
	},
])
```

### 3. Unlink Records

When a table owns foreign keys to other rows, you may need to drop those references before deleting the parent. 

The drainer supports `:action => :unlink` with a `:key` so it can nullify the column. 

For example, the `:trigger` steps below remove references from the `id_source` column first and then delete the orphaned rows:

```ruby
BlackStack::Drainer.add_steps([
  { table: :trigger, action: :unlink, key: :id_source },
  { table: :trigger, action: :unlink, key: :id_action },
  { table: :trigger, action: :unlink, key: :id_rule },
  { table: :trigger, action: :unlink, key: :id_link },
])
```

### 4. Batch Size

Each delete/unlink loop pulls up to `:batch_size` rows before issuing the destructive SQL, so setting it smaller keeps transactions lightweight during draining and larger values improve throughput once you trust the performance.

```ruby
BlackStack::Drainer.set(
	batch_size: 200 # process two hundred rows per iteration for safer draining
)
```

You can also override batch size per step when a specific table is expensive (for example `rule_instance`):

```ruby
BlackStack::Drainer.add_steps([
	{ table: :rule_instance, action: :unlink, key: :id_rule_instance, batch_size: 50 },
	{ table: :rule_instance, action: :delete, batch_size: 50 },
])
```

### 5. Disable Constraints Per Step

For very heavy tables with many foreign keys/triggers, the drainer can temporarily disable constraints for one step using `disable_constraints: true`.

```ruby
BlackStack::Drainer.add_steps([
	{ table: :rule_instance, action: :unlink, key: :id_rule_instance, batch_size: 50, disable_constraints: true },
	{ table: :rule_instance, action: :delete, batch_size: 50, disable_constraints: true },
])
```

How it works:

- Before the step: `ALTER TABLE ... DISABLE TRIGGER ALL`
- After the step (always, even on errors): `ALTER TABLE ... ENABLE TRIGGER ALL`

Important:

- PostgreSQL only.
- Requires elevated DB permissions.
- While disabled, FK checks/triggers are bypassed for that table. Use only when your unlink/delete order is correct.

### 6. Accounts Auto-Deletion

The `:account_auto_delete` lambda is invoked before the draining loop to flag idle accounts for removal. 

By default, it selects accounts with no logins or transactions within the last `days` window and marks them as `delete_time` candidates so they eventually reach the draining retention threshold.

```ruby
BlackStack::Drainer.set(
	account_auto_delete: lambda { |limit:, days:|
		DB[:account]
			.where(delete_time: nil)
			.where(Sequel.lit("last_login < NOW() - INTERVAL '#{days} days'"))
			.limit(limit)
			.select_map(:id)
	}
)
```

### 7. After Draining Hook

Use `:after_draining_hook` to invoke external cleanup once every account finishes draining. The drainer calls this lambda with the drained account ID so you can notify other micro-services, delete cloud assets (e.g.: like AWS/S3), or fire webhooks.

```ruby
BlackStack::Drainer.set(
  after_draining_hook: lambda { |id_account, logger: nil|
    logger ||= BlackStack::DummyLogger.new(nil)
	# Delete AWS/S3 files or call proprietary micro-services requesting deletion.
    logger.log("Notified ecosystem that account #{id_account} was drained")
  }
)
```

