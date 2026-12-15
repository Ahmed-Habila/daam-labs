# Pharmacy REST API

Express API used by `../tp3_frontend`. It stores its data in MongoDB using
Mongoose models and provides registration, login, and authenticated profile
lookup.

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

If upgrading a database created before order status was removed, run
`npm run migrate:remove-order-status` once to unset the old `status` field from
all existing orders.

## Endpoints

- `POST /api/auth/register` — accepts `{ "name", "email", "password" }`;
  creates a client account and returns `{ "user": { "id", "name", "role" },
  "token" }`.
- `POST /api/auth/login` — accepts `{ "email", "password" }` and returns the
  same user and token shape.
- `GET /api/auth/me` — requires `Authorization: Bearer <token>` and returns the
  current user.
- `GET /api/products` — returns the product list for browsing.
- `POST /api/products` — creates a product; pharmacist token required.
- `PUT /api/products/:id` — updates a product; pharmacist token required.
- `DELETE /api/products/:id` — deletes a product; pharmacist token required.
- `POST /api/orders` — places a client order and decrements stock. Send
  `{ "items": [{ "productId": "<id>", "quantity": 2 }] }` with a client token.
- `GET /api/orders` — returns the authenticated client's orders, newest first,
  including the order date, saved medicine names and prices, quantities, and
  total.
- `GET /api/health` — checks API availability.

Passwords are hashed before storage. Public registration always assigns the
`client` role. To provision a pharmacist, set `PHARMACIST_NAME`,
`PHARMACIST_EMAIL`, and `PHARMACIST_PASSWORD` in the environment, then run
`npm run create:pharmacist`. Pharmacist accounts can then use the regular login
endpoint.

Controllers, routes, and middleware are kept in `src/controllers/`,
`src/routes/`, and `src/middleware/`. Run the API tests with `npm test`.
