# Pharmacy frontend

Flutter client for the Express API in `../tp3-backend`. It provides client
registration and login, and keeps the authenticated user's ID, name, role, and
JWT in the Riverpod `sessionProvider`, persisting the active session in secure
device storage.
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

By default, Android emulators connect to `https://10.0.2.2:3000/api`; web,
desktop, and iOS use `https://localhost:3000/api`. Override this with
`--dart-define=API_BASE_URL=https://<host>:3000/api` when using a physical
device or a different backend host.
For an Android debug build, generate the backend certificate before launching
Flutter; the script copies its CA into an ignored local asset that the Dart
HTTPS client trusts. Rebuild the app after generating or changing certificates.
Desktop and browser clients require the CA in their operating system/browser
trust store.

## Connect an Android phone

Generate the backend's local certificate, connect the phone and computer to the
same Wi-Fi, then run:

```powershell
flutter devices
flutter run --dart-define=API_BASE_URL=https://192.168.1.25:3000/api
```

Replace `192.168.1.25` with the computer's Wi-Fi IPv4 address. The Android
debug build trusts user-installed CA certificates; release builds do not trust
local development certificates.

Public registration creates client accounts. Pharmacist accounts must be
provisioned by the application operator; the login response returns the role
for either account type.
