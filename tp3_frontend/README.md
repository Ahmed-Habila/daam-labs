# Pharmacy frontend

Flutter client for the Express API in `../tp3-backend`. It provides client
registration and login, and keeps the authenticated user's ID, name, role, and
JWT in the Riverpod `sessionProvider` for the lifetime of the app process.
Pharmacists can browse, add, edit, and delete products from the product
management dashboard. Clients can browse and search medicines, then open a
product to view its description, price, and available quantity. The client
shopping cart is managed with Riverpod; placing an order saves it to MongoDB
and updates the corresponding product stock. Clients can review current and
previous orders, including their dates, items, quantities, and totals. The
settings screen lets users choose English or French and switch between light
and dark themes; these preferences persist with `shared_preferences`. Client
medicine-search queries are stored securely per user with
`flutter_secure_storage`. Authenticated users can edit their name and password,
choose an address on an OpenStreetMap map, and upload or replace a profile
picture. The map and address lookup need an internet connection and use
OpenStreetMap services.

## Run

Start the backend first, then run:

```sh
flutter pub get
flutter run
```

By default, Android emulators connect to `http://10.0.2.2:3000/api`; web,
desktop, and iOS use `http://localhost:3000/api`. Override this with
`--dart-define=API_BASE_URL=http://<host>:3000/api` when using a physical device
or a different backend host.

Public registration creates client accounts. Pharmacist accounts must be
provisioned by the application operator; the login response returns the role
for either account type.
