## UI Components

Build screens in MySaaS by reusing established extension layout patterns.

- [1. Goal](#1-goal)
- [2. Prerequisites](#2-prerequisites)
- [3. Tables](#3-tables)
- [4. Buttons](#4-buttons)
- [5. Dropdown Buttons](#5-dropdown-buttons)
- [6. Badges](#6-badges)
- [7. Forms With Input Boxes](#7-forms-with-input-boxes)
- [8. Calendars](#8-calendars)
- [9. Panels With Span Grid](#9-panels-with-span-grid)
- [10. UI Checklist](#10-ui-checklist)
- [11. Troubleshooting](#11-troubleshooting)

### 1. Goal

At the end of this guide you will be able to:

1. Build reusable UI components in ERB following MySaaS conventions.
2. Keep visual consistency across screens.
3. Compose complete screens with tables, actions, forms, and layouts.

### 2. Prerequisites

1. You are in your MySaaS root folder.
2. You exported GITHUB_TOKEN.
3. You can run the web app locally.

```bash
cd ~/my.saas
export GITHUB_TOKEN='<token>'
```

### 3. Tables

Use this base structure for list views:

```erb
<div class="span12 box">
  <p><b>Records:</b> <%=from_row.to_label%> to <%=to_row.to_label%> <b>of</b> <%=total_rows.to_label%></p>
  <table class="table table-condensed">
    <thead>
      <tr>
        <th>number</th>
        <th>subscr.</th>
        <th>period</th>
        <th>due</th>
        <th align='right'>total</th>
        <th>status</th>
      </tr>
    </thead>
    <tbody>
      <% DB[q].all { |row| %>
      <tr>
        <td><a href='./detail?id=<%=row[:id]%>'>#<%=row[:id].to_s.to_guid%></a></td>
        <td align='right'><%=row[:ref_code]%></td>
        <td align='right'><%=row[:period_from].strftime('%b %d, %Y')%></td>
        <td align='right'><%=row[:period_to].strftime('%b %d, %Y')%></td>
        <td align='right'>$ <%= sprintf('%.2f', row[:total].to_f) %></td>
        <td>
          <span class='badge badge-<%=status_color(row[:status])%>'>
            <%=status_label(row[:status]).to_s.downcase%>
          </span>
        </td>
      </tr>
      <% } %>
    </tbody>
  </table>
  <div class="pagination"></div>
</div>
```

Pagination hook:

```html
<script>
  $(document).ready(function() {
    drawPagination($(".pagination"), <%=page_number%>, <%=total_pages%>);
  });
</script>
```

Empty state pattern:

```erb
<% if n == 0 %>
<center>
  <h4>No records found.</h4>
  <p>Use the top action button to create your first record.</p>
</center>
<% end %>
```

### 4. Buttons

Use contextual button styles to guide user actions:

```erb
<a class='btn btn-green' href='/settings/filter_create'>Create</a>
<a class='btn btn-red' href='/settings/filter_delete?id=<%=row[:id].to_guid%>'>Delete</a>
<a class='btn btn-gray' href='/settings'>Cancel</a>
```

Guidelines:

1. Primary action: one per panel.
2. Destructive action: always red.
3. Secondary action: neutral style.

### 5. Dropdown Buttons

Use dropdown actions when a row has multiple related commands:

```erb
<div class="btn-group">
  <a class="btn btn-blue" href="#">Actions</a>
  <a class="btn btn-blue dropdown-toggle" data-toggle="dropdown" href="#">
    <span class="caret"></span>
  </a>
  <ul class="dropdown-menu">
    <li><a href="/settings/edit?id=<%=row[:id].to_guid%>">Edit</a></li>
    <li><a href="/settings/duplicate?id=<%=row[:id].to_guid%>">Duplicate</a></li>
    <li><a href="/settings/archive?id=<%=row[:id].to_guid%>">Archive</a></li>
  </ul>
</div>
```

### 6. Badges

Badges pattern:

```erb
<span class='badge badge-<%=status_color(status)%>'>
  <%=status_label(status)%>
</span>
```

Use badges for state-only information, not for actions.

### 7. Forms With Input Boxes

Use aligned labels and input groups:

```erb
<form action="/settings/filter_save" method="post" class="form-horizontal">
  <div class="control-group">
    <label class="control-label" for="name">Name</label>
    <div class="controls">
      <input id="name" name="name" type="text" class="input-xxlarge" value="<%=entity[:name].to_s%>">
    </div>
  </div>

  <div class="control-group">
    <label class="control-label" for="notes">Notes</label>
    <div class="controls">
      <textarea id="notes" name="notes" class="input-xxlarge" rows="4"><%=entity[:notes].to_s%></textarea>
    </div>
  </div>

  <div class="control-group">
    <div class="controls">
      <button type="submit" class="btn btn-blue">Save</button>
    </div>
  </div>
</form>
```

### 8. Calendars

For date input, use an input compatible with your datepicker setup:

```erb
<div class="control-group">
  <label class="control-label" for="start_date">Start Date</label>
  <div class="controls">
    <input id="start_date" name="start_date" type="text" class="datepick" value="<%=start_date.to_s%>">
  </div>
</div>
```

```html
<script>
  $(document).ready(function() {
    $('.datepick').datepicker({ format: 'yyyy-mm-dd', autoclose: true });
  });
</script>
```

### 9. Panels With Span Grid

Use span2/span3/span4 blocks to distribute information density:

```erb
<section class="row-fluid">
  <div class="span3 box">
    <h4>Summary</h4>
    <p>Short metrics.</p>
  </div>

  <div class="span6 box">
    <h4>Main Content</h4>
    <p>Table, form, or timeline.</p>
  </div>

  <div class="span3 box">
    <h4>Actions</h4>
    <a class='btn btn-blue' href='#'>Run</a>
  </div>
</section>
```

Balance guidelines:

1. span2 or span3 for compact widgets.
2. span4 to span6 for core content.
3. Keep total width aligned with row-fluid layout.

### 10. UI Checklist

1. Route exists in app.rb under /settings.
2. View file exists in views/<screen>.erb.
3. Navbar uses nav2 or nav3.
4. Main content wrapped in box container.
5. Empty state included.
6. Buttons follow color semantics.
7. Forms use aligned labels and controls.
8. Pagination included when needed.

### 11. Troubleshooting

1. Route returns 404:
   Confirm screen route was inserted in extension app.rb and extension is appended in MySaaSFile.
2. Template not found:
   Confirm erb path matches /extensions/<slug>/views/<screen>.
3. Dropdown not opening:
   Confirm required JS assets are loaded in the layout.
4. Calendar not rendering:
   Confirm datepicker JS/CSS is loaded and selector matches class/id.
5. Misaligned grid:
   Confirm span widths per row are consistent with your CSS grid.
