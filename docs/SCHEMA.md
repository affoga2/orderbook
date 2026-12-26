# Structure and database schema

## Folders

```
lib/
  main.dart                  start-up: database, notifications, runApp
  app.dart                   MaterialApp, themes, bottom navigation (6 tabs)
  core/
    database/                Drift tables, AppDatabase, generated code
    notifications/           reminder scheduling
    providers.dart           live lists every module shares
    format.dart              peso, quantity and date formatting
    widgets/                 shared widgets (empty state, pickers, form fields)
  features/
    schedule/                one folder per module, all the same shape
      data/                  DAO (Drift queries)
      domain/                plain Dart: totals, reminder times, statuses
      presentation/          screens and widgets
    prices/  recipes/  costing/  customers/  analytics/  settings/
test/                        calculations, backup, and one flow per module
```

## Conventions

- Money is stored as whole centavos (`INTEGER`), so totals never pick up rounding errors.
- Quantities are `REAL` (1.5 kg).
- Order totals, balances, paid badges and recipe costs are calculated, never stored.
- Settings (theme, the N for "Regular") live in app preferences, not in a table.

## Tables

`?` = optional. Every table has an auto-increment `id`.

| Table | Columns | When its parent is deleted |
|---|---|---|
| Customers | name, phone?, email?, address?, notes?, tag (new / regular), createdAt | |
| Products | name, category, unit, price, notes?, photo? | |
| Orders | customerId, scheduledAt, status (pending / confirmed / done / cancelled), fulfilment (pickup / delivery), deliveryFee, notes?, itemsPrepared, handedOver, createdAt | customer: blocked while orders exist |
| OrderItems | orderId, productId?, name, unit, quantity, unitPrice | order: deleted; product: link cleared |
| Payments | orderId, kind (downpayment / balance), amount, paidAt | order: deleted |
| Reminders | orderId, minutesBefore | order: deleted |
| Recipes | name, servings, photo?, steps (text, one per line), productId? | product: link cleared |
| RecipeIngredients | recipeId, name, quantity, unit, unitPrice, checked | recipe: deleted |
| PurchaseLists | name, createdAt | |
| PurchaseItems | listId, name, quantity, unit, unitPrice (estimate), actualPaid? (amount paid for the whole line), bought | list: deleted |

`OrderItems` copies the product's name, unit and price, so changing a price later
does not change old orders. An item with no `productId` is a one-off custom item.

An order's total is its items plus the delivery fee (0 for pickups).

A booking and an order are the same record; a Pending order is a booking.

"Downpayment received" and "fully paid" on the order checklist come from
`Payments`, so the checklist can never disagree with the balance.
