# Testing Guide

This document explains the three types of tests used in this project — **unit**, **widget**, and **integration** — what each is responsible for, where the boundary sits, and how they're organized in this codebase specifically. Read before writing any test.

eGrocer is mid-migration from `Provider`/`ChangeNotifier` to `flutter_bloc`/Cubit (see the standing rule in `pubspec.yaml:20-22`: every new network call goes through Dio and Cubit, `provider`/`http` leave with the last provider-era repository). That migration state is not a footnote here — it changes what's testable *today* versus what becomes testable as each screen moves over, so each section below says which one applies.

---

## The testing pyramid

```
        ▲
       / \        Integration tests — few, slow, real device + real backend
      /---\       tests a full user FLOW across multiple features
     /     \
    /-------\     Widget tests — some, fast, no device
   /         \    tests a widget's reaction to a given state/condition
  /-----------\
 /             \  Unit tests — many, fastest, no widgets at all
/---------------\ tests a single class/function in isolation
```

| Layer | Runs on | Speed | What it proves |
|---|---|---|---|
| Unit | Dart VM | milliseconds | Given this input, does this function/class/state-machine produce the correct output? |
| Widget | Dart VM (fake render tree) | fast | Given this state/condition, does the UI render and react correctly? |
| Integration | Real device/emulator/simulator | slow | Does the whole app work end-to-end, with real navigation and a real backend? |

---

## 1. Unit testing

**What it tests:** a single class or function, isolated from Flutter's widget tree, the network, and the device. No `pumpWidget`, no rendering, no real backend call.

### The seam eGrocer is missing — and where it already exists

A unit test isolates the class under test by swapping its dependencies for fakes. That requires the dependency to be *injected* — passed in through a constructor — rather than reached for internally.

**Old-style `ChangeNotifier` providers don't have this seam.** `CheckoutProvider` (`lib/provider/checkoutProvider.dart:29`) and `CartListProvider` (`lib/provider/cartListProvider.dart:30`) call the top-level `*Api.dart` functions directly and inline — `getAddressApi(...)` at `checkoutProvider.dart:137`, `getCartListApi(...)` at `cartListProvider.dart:72`. There's no constructor to hand a mock network layer to. Until a provider migrates to a Cubit, its network-calling methods are **not unit-testable** — only its pure, non-network methods are (see below).

**New Cubits have the seam.** `CheckoutCubit(this._repository)` (`checkout_cubit.dart:15`) and `PaymentMethodsCubit(this._repository)` (`payment_methods_cubit.dart:58`) take their repository through the constructor, so a `MockCheckoutRepository` (via `mocktail`) can stand in for the real one in a `bloc_test`. `PlaceOrderCubit` takes two: `PlaceOrderCubit({required CheckoutRepository repository, required PaymentService paymentService})` (`place_order_cubit.dart:19-24`).

One exception worth knowing if it's ever pointed to as the reference example: `ThemePaletteCubit()` (`theme_palette_cubit.dart:30`) takes no repository — it calls `Dio().get(...)` inline — so it is *not* constructor-injectable the way the checkout cubits are. Use `CheckoutCubit`/`PaymentMethodsCubit` as the pattern to copy, not `ThemePaletteCubit`.

### The bigger catch: `BuildContext` is required almost everywhere

This is the one thing that makes eGrocer's Cubit testing genuinely different from a typical `bloc_test` setup, and it's worth understanding before writing the first Cubit test.

Every network-calling method on the *new* repositories and cubits still takes `required BuildContext context` — `CheckoutRepository.getDefaultAddress({required BuildContext context})` (`checkout_repository.dart:17-19`), `PaymentMethodsRepository.getPaymentMethods({required BuildContext context})` (`payment_methods_repository.dart:19-21`), `CheckoutCubit.loadCheckout({required BuildContext context, ...})` (`checkout_cubit.dart:38-41`), `PlaceOrderCubit.placeOrder({required BuildContext context, ...})` (`place_order_cubit.dart:33-36`). This is documented, not accidental — `payment_methods_repository.dart:6-8`:

> "The `BuildContext` is passed through rather than designed away: `sendApiRequest` needs one for the 401 handler, and unpicking that belongs to its own change, not this one."

`sendApiRequest` itself (`lib/helper/utils/generalMethods.dart:118-128`) actually makes `context` optional and doesn't use it for the 401 path — the 401 logout reaches for the global `navigatorKey.currentContext` instead (`generalMethods.dart:207-209`). The `context` parameter survives on every call site above it purely because it's required by the *cubit/repository* layer, not because `sendApiRequest` needs it.

**Practical effect:** a `bloc_test` on `loadCheckout`, `placeOrder`, `setSelectedAddress`, `refreshCharges`, `setDeliveryMode`, or `setSelectedTime` needs a real `BuildContext` (from a widget test, e.g. `tester.element(find.byType(...))`), not a bare Dart-VM unit test. `checkout_cubit.dart:86` and `place_order_cubit.dart:59` even check `context.mounted` mid-flow, so a fake/mock `BuildContext` object won't cut it either.

**What's genuinely context-free and unit-testable today:**
- `CheckoutCubit.setSelectedDate`, `setOrderNote`, `setUseWallet`, `buildRequest` (`checkout_cubit.dart:221,260,266,274`) — pure state math over `CheckoutData`, no context, no network.
- `PaymentMethodsCubit.selectPaymentMethod` (`payment_methods_cubit.dart:79`), `PlaceOrderCubit.reset()` (`place_order_cubit.dart:147`).
- `CheckoutRepository.buildParams(PlaceOrderRequest request)` (`checkout_repository.dart:127`) — explicitly marked `// Visible for testing` at line 119.
- `checkout_state.dart` in full (283 lines) — `CheckoutData`, `copyWith`, derived getters like `walletUsedAmount`/`payableAmount` — zero context, zero async.

Start Cubit unit tests here. The context-coupled methods (loading, placing an order) are better covered as widget tests for now, and the `BuildContext` requirement is itself a signal for a future cleanup — not something to work around with an elaborate fake.

### Models

**What's in scope:** `fromJson`/`toJson` parsing on everything in `lib/models/`.

The parsing style is inconsistent by code age, and that inconsistency is itself useful test coverage to have:

- Most models (`productListItem.dart`, `cart.dart`, `checkout.dart`) manually cast every field with `.toString()`, even numeric/boolean ones — e.g. `productListItem.dart:78`. A backend type change (int → string, or a renamed key) throws a runtime `TypeError` exactly here, which is what a unit test locks in.
- `customField.dart` is the defensive outlier: static helpers (`_readString`, `_readBool`, `_readOptions`, `_firstTranslation`, lines 142-214) try multiple key spellings, per its own doc comment explaining the endpoint's shape wasn't finalized when written. `CustomFieldValues.fromJson` (235-250) accepts a Map, a JSON string, or null, and silently swallows decode errors — a good target for a "given malformed JSON, does this degrade instead of throw" test.

**A real, live bug to use as the worked example** — `CartItem.toJson()`, `lib/models/cart.dart:133-134`:

```dart
data['is_deliverable'] = isDeliverable;
data['is_deliverable'] = isUnlimitedStock;
```

Line 134 overwrites the same key set correctly one line above. The outgoing payload's `is_deliverable` field actually carries the unlimited-stock value, and `is_unlimited_stock` is never sent at all. A round-trip test —

```dart
test('toJson does not let is_unlimited_stock clobber is_deliverable', () {
  final json = CartItem(isDeliverable: true, isUnlimitedStock: false, /* ... */).toJson();
  expect(json['is_deliverable'], isTrue);
  expect(json['is_unlimited_stock'], isFalse);
});
```

— fails today, and is exactly the class of bug (right-looking code, wrong key reused) that a `find.text()` widget test would never catch, because nothing about it is visible in the UI.

**Where parsing happens:** inconsistent, same age split. Legacy code parses inline inside providers (`cartProvider.dart:43,90` calls `Cart.fromJson` directly; `recentlyVisitedProvider.dart:26`, `productList.dart:27,48` likewise). New repository code centralizes it — `checkout_repository.dart:50` calls `Checkout.fromJson(response).data!` before returning to the cubit.

### Tooling

```yaml
dev_dependencies:
  bloc_test: ^10.0.0
  mocktail: ^1.0.5
  flutter_lints: ^6.0.0
  integration_test:
    sdk: flutter
```

`pubspec.yaml`'s `dev_dependencies:` block is currently empty (line 70) — none of the above are installed yet. These are the current latest stable versions as of this doc; re-check before pinning if time has passed. `mocktail` over `mockito`: no code generation, works directly against the constructor-injected repositories above.

---

## 2. Widget testing

**What it tests:** given a condition (a prop value, or a Cubit/Provider state), does the widget render and behave correctly. The core question is always **"given X, should the UI show/do Y?"**

**Worth testing:** widgets with real branching (`ProductCardV2CartButton`'s stock/quantity states), widgets with user interaction, shared `lib/helper/generalWidgets/` (reused everywhere, so a regression there is high-impact), a screen driven by `BlocBuilder`/`Consumer`.

**Not worth testing:** purely static/presentational widgets with no conditionals.

### The mental model: no real clock

`tester.pump()` advances one frame; `tester.pump(duration)` advances by a fixed amount; `tester.pumpAndSettle()` pumps until nothing is scheduled — only safe for finite/one-shot animations.

### What a bare `MaterialApp(home: widget)` harness is missing here

Three things `main.dart` wires up that most widgets depend on, and a naive test harness won't have:

1. **`context.colors`.** `KigenColors` is a `ThemeExtension` attached by `buildKigenTheme(...)` (`lib/theme/kigen/kigen_theme.dart:23`). `context.colors` (`kigen_colors.dart:175-177`) does `Theme.of(this).extension<KigenColors>()!` — a force-unwrap, by design ("a missing extension is a setup bug" per its own comment). A test harness must build its `ThemeData` through `buildKigenTheme(Brightness.light)` (the `KigenPrimitives.fallback` default is fine for tests — no network needed), not a bare `ThemeData()`.
2. **`getTranslatedValue`.** (`generalMethods.dart:732-736`) reads `context.read<LanguageProvider>().currentLanguage[jsonKey]`, falling back to an offline map, then the raw key. It needs a `ChangeNotifierProvider<LanguageProvider>` ancestor or `context.read` throws `ProviderNotFoundException`. Unlike a DI-registry lookup, a *missing* provider throws — but a provider seeded with an *empty* map degrades gracefully to the raw key, which is good enough for most widget tests.
3. **Feature-scoped Bloc ancestors.** `CheckoutCubit`, `PlaceOrderCubit`, and `PaymentMethodsCubit` are **not** registered in `main.dart`'s app-wide `MultiProvider` — only `BlocProvider<ThemePaletteCubit>` is (`main.dart:126-128`). The three checkout cubits are provisioned per-route instead, in `routeGenerator.dart:271-291`, wrapped around `checkoutScreen` specifically:

   ```dart
   // Scoped to the route, not the app: an abandoned checkout should leave
   // nothing behind, and a fresh one must not inherit the last one's
   // address, slot or half-finished payment.
   case checkoutScreen:
     return CupertinoPageRoute(
       builder: (_) => MultiBlocProvider(
         providers: [
           BlocProvider<CheckoutCubit>(create: (_) => CheckoutCubit(checkoutRepository)),
           BlocProvider<PlaceOrderCubit>(create: (_) => PlaceOrderCubit(...)),
           BlocProvider<PaymentMethodsCubit>(create: (_) => PaymentMethodsCubit(...)),
         ],
         child: CheckoutScreen(...),
       ),
     );
   ```

   Any widget test under `lib/features/checkout/widgets/` must reproduce this exact `MultiBlocProvider` shape itself — it won't inherit it from a shared app-level harness the way `CartListProvider`-backed widgets do.

The fix, same idea as any Flutter project: one shared `test/helpers/pump_app.dart` that builds the Kigen theme, seeds a stub `LanguageProvider`, and takes an optional list of extra providers/`BlocProvider`s for the checkout-scoped case.

### Mocking the Cubit vs. the real one

For a widget behind `BlocBuilder<CheckoutCubit, CheckoutState>`, prefer mocking the Cubit itself (`bloc_test` ships a mockable `Cubit<State>` base plus `whenListen` to force a state instantly). This decouples "is the UI correct given this state" from "does the Cubit's logic actually produce this state" — the latter is the unit test from section 1. Only fall back to a real Cubit + mocked repository when the *timing* of a transition is what's under test.

For legacy `ChangeNotifierProvider`-backed widgets (`CartListProvider`, `CheckoutProvider`), the same idea is harder to apply cleanly, precisely because of the missing DI seam from section 1 — there's no injected repository to mock underneath the provider. In practice this means: test the *widget's reaction to a given provider state* by constructing the real provider and mutating its public fields/calling its synchronous methods directly (skip anything that calls a `*Api` function), rather than mocking a dependency that doesn't exist as one.

### Example — a data-driven conditional widget

`ProductCardV2CartButton` (`lib/helper/generalWidgets/productCardV2CartButton.dart`) branches three ways: `multiVariant == true` shows an "+Add / N Option" button (lines 39-40, 154-226); otherwise, inside `Consumer<CartListProvider>` (43-68), `qty == 0` with `variant.status == "0"` or (`!isUnlimitedStock && stock <= 0`) collapses to nothing (57-64); `qty == 0` and in stock shows a plus button; `qty > 0` shows a `-/qty/+` stepper (66, 95-129).

```dart
testWidgets('collapses to nothing when out of stock and quantity is zero', (tester) async {
  await pumpApp(tester, ProductCardV2CartButton(
    product: fakeProduct(isUnlimitedStock: false),
    variant: fakeVariant(status: "1", stock: 0),
  ), providers: [ChangeNotifierProvider<CartListProvider>.value(value: emptyCartList)]);

  expect(find.byType(SizedBox), findsOneWidget); // SizedBox.shrink()
  expect(find.text('+'), findsNothing);
});

testWidgets('shows the stepper once quantity is above zero', (tester) async {
  await pumpApp(tester, ProductCardV2CartButton(
    product: fakeProduct(isUnlimitedStock: true),
    variant: fakeVariant(status: "1", stock: 10),
  ), providers: [ChangeNotifierProvider<CartListProvider>.value(value: cartListWithQty(2))]);

  expect(find.text('2'), findsOneWidget);
});
```

`gradientBtnWidget` (`lib/helper/generalWidgets/widgets.dart:3-44`, the app's primary button — despite the name, it's a flat brand fill, not a gradient, after the recent theme cleanup) is the simplest possible case: `enabled: false` both greys the fill and turns the tap into a no-op (line 16) — "given `enabled: false`, verify the disabled fill *and* that `callback` never fires" is one clean test.

### Golden tests

`matchesGoldenFile(...)` pixel-diffs a widget against a saved reference — catches visual regressions a `find.text()` assertion wouldn't. Reserve for a handful of key components (the Kigen button/card primitives are good candidates, since a theme regression there is systemic) rather than everything — goldens need deliberate regeneration on intentional visual changes.

---

## 3. Integration testing

**What it tests:** the whole app, running for real on a device/emulator/simulator, real navigation, real (or staging) backend — no mocks anywhere in the chain.

**Organization — by flow, not by feature**, same reasoning as any app: unit/widget tests mirror `lib/features/X/...` or `lib/{provider,models,repositories}` 1:1; integration tests test the seams *between* features, so they're named after the journey:

```
integration_test/
  add_to_cart_and_checkout_flow_test.dart
  place_order_cod_flow_test.dart
  prescription_upload_flow_test.dart
```

**One prerequisite this app doesn't have yet:** stable `Key`s on the widgets a flow test needs to target. A scan of `lib/screens/` found `ValueKey`s only on the intro slider (`introSliderScreen.dart:66,83`) — none on the login form, cart, or checkout's place-order button. Before the first flow test, add `Key`s to the handful of interactive widgets each flow drives (email/password fields, add-to-cart button, place-order button) — cheap, and it's the difference between a flow test that survives a copy change and one that breaks on wording.

```dart
IntegrationTestWidgetsFlutterBinding.ensureInitialized();

void main() {
  testWidgets('add a product to cart and reach checkout', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_to_cart_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cart_checkout_button')));
    await tester.pumpAndSettle();

    expect(find.byType(CheckoutScreen), findsOneWidget);
  });
}
```

This is the only layer where real payment SDKs (Stripe, Razorpay, etc.) and real network calls run — reserve it for a handful of critical flows given how many payment gateways this app integrates, not one test per screen. Cash on Delivery is the cheapest gateway to exercise end-to-end since it needs no sandbox account.

---

## Keeping fixtures honest

Unit-test fixtures (the hand-written JSON passed to `fromJson`) are frozen assumptions — they don't know if the real backend changes. Don't make unit tests fetch live data to compensate; that turns a fast, deterministic test into a slow, flaky one.

1. Fetch a real sample response separately, outside the test run (Postman, curl, or the staging host) — a manual step, on your own schedule.
2. Save it as a static fixture (`test/fixtures/product_list_response.json`) and update it when you know the backend contract changed.
3. Re-run the unit test against the updated fixture — if `fromJson` doesn't handle the new shape, it fails immediately, before shipping.

---

## Folder structure

```
test/
  helpers/
    pump_app.dart                             # shared widget-test harness: Kigen theme + LanguageProvider stub
  features/
    checkout/
      cubits/
        checkout_cubit_test.dart              # unit — context-free methods only, see section 1
      widgets/
        choose_payment_card_test.dart         # widget — needs the route-scoped MultiBlocProvider
  models/
    cart_test.dart                            # unit — the is_deliverable/is_unlimited_stock round-trip
    product_list_item_test.dart               # unit
  helper/
    generalWidgets/
      product_card_v2_cart_button_test.dart   # widget
  fixtures/
    product_list_response.json                # real API sample, manually refreshed
  themed_assets_test.dart                      # existing — asset-integrity guard, not app logic; keep separate

integration_test/
  add_to_cart_and_checkout_flow_test.dart
```

`test/themed_assets_test.dart` already exists and is worth understanding before adding to `test/`: it's a plain `flutter_test` file with bare `test()` blocks (no `testWidgets`, no bloc/mocking) that reads real files off disk and asserts light/dark asset-pair invariants. It's a different category from everything above — a repo-convention guard, not a test of app logic — so it's listed separately rather than folded into `features/` or `models/`.

## Dependencies (to be added when implementation starts)

```yaml
dev_dependencies:
  bloc_test: ^10.0.0       # blocTest() helper for Cubit unit tests; MockCubit + whenListen for widget tests
  mocktail: ^1.0.5         # fakes repositories (CheckoutRepository, PaymentMethodsRepository), no code generation
  flutter_lints: ^6.0.0
  integration_test:
    sdk: flutter            # ships with the Flutter SDK, no pub.dev version
```
