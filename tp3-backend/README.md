# Pharmacy REST API

Express API used by `../tp3_frontend`. It stores its data in MongoDB using
Mongoose models and provides registration, login, and authenticated profile
management.

## Setup

```sh
npm install
```

Copy `.env.example` to `.env`, set `JWT_SECRET` to a long random secret, and
ensure MongoDB is running. Then start the API:

```sh
npm start
```

The API listens on port `3000` by default and connects to the database selected
by `MONGODB_URI` (defaults to `mongodb://127.0.0.1:27017/pharmacy`). Mongoose
models for `User`, `Product`, and `Order` are in `src/models/`. `PORT` and
`MONGODB_URI` can be overridden in `.env`.

## Local HTTPS

The server requires TLS certificates by default. On Windows, find the computer's
Wi-Fi IPv4 address with `ipconfig`, then generate a local CA and a server
certificate containing that IP in its subject alternative names:

```powershell
.\scripts\create-local-cert.ps1 -LanIp 192.168.1.25
```

Replace the example address with the computer's actual IPv4 address. The
generated files are ignored by Git. The script also copies the public CA
certificate into the Flutter debug assets so Dart's HTTPS client can trust the
local backend certificate. The certificate covers the emulator's `10.0.2.2`
host alias. Installing `rootCA.crt` on Android is optional for the Flutter app,
but can help when testing the HTTPS endpoint in a browser. Do not copy or commit
either `.key` file. If the Wi-Fi IP changes, regenerate the certificates and
rebuild the Flutter app.
If OpenSSL cannot find `openssl.cnf`, set PowerShell's `OPENSSL_CONF` variable
to the configuration file belonging to the OpenSSL installation, then rerun
the script.

The provided `.env.example` includes the certificate paths. Add those paths to
your existing `.env` if needed. `npm start` serves HTTPS on port `3000`; HTTP
is available only when explicitly enabled with `ALLOW_INSECURE_HTTP=true` for
temporary, non-production development.

If upgrading a database created before order status was removed, run
`npm run migrate:remove-order-status` once to unset the old `status` field from
all existing orders.

## Endpoints

- `POST /api/auth/register` — accepts `{ "name", "email", "password" }`;
  creates a client account and returns the user profile and authentication
  token.
- `POST /api/auth/login` — accepts `{ "email", "password" }` and returns the
  same profile and token shape.
- `GET /api/auth/me` — requires `Authorization: Bearer <token>` and returns the
  current user.
- `POST /api/auth/logout` — revokes the authenticated server-side session.
- `PATCH /api/auth/profile` — updates the authenticated user's name, address,
  coordinates, and optionally their password.
- `PUT /api/auth/profile/photo` — accepts a multipart `photo` file (JPEG, PNG,
  or WebP, up to 5 MB) and updates the authenticated user's profile image.
  Uploaded files are served from `/uploads/profile-pictures/` and stored in
  `uploads/profile-pictures/`; keep this directory on persistent storage when
  deploying the backend.
- `GET /api/products` — returns up to 100 products for browsing.
- `POST /api/products` — creates a product; pharmacist token required.
- `PUT /api/products/:id` — updates a product; pharmacist token required.
- `DELETE /api/products/:id` — deletes a product; pharmacist token required.
- `POST /api/orders` — places a client order and decrements stock. Send
  `{ "items": [{ "productId": "<id>", "quantity": 2 }] }` with a client token.
- `GET /api/orders` — returns the authenticated client's orders, newest first,
  including the order date, saved medicine names and prices, quantities, and
  total.
- `GET /api/health` — checks API availability.

Passwords are hashed with bcrypt before storage. Each login creates a
server-side session and an 8-hour signed token; expired sessions are removed
automatically, and logout revokes the current session. Tokens are held in
Flutter secure storage on the device. Mongoose uses fixed, validated query
filters with filter sanitization enabled rather than accepting raw MongoDB
query objects from requests. Public registration always assigns the `client`
role. To provision a pharmacist, set `PHARMACIST_NAME`,
`PHARMACIST_EMAIL`, and `PHARMACIST_PASSWORD` in the environment, then run
`npm run create:pharmacist`. Pharmacist accounts can then use the regular login
endpoint.

Controllers, routes, and middleware are kept in `src/controllers/`,
`src/routes/`, and `src/middleware/`. Run the API tests with `npm test`.

## Run on a phone

Follow the local HTTPS steps above, install the generated CA certificate on the
phone, and replace the example address with the computer's Wi-Fi IPv4 address:

```powershell
flutter devices
flutter run --dart-define=API_BASE_URL=https://192.168.1.4:3000/api
```