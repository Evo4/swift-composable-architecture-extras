## FormValidation

A declarative form validation system for TCA that handles field-level validation rules and reducer integration with automatic error state management.

## Quick Start

```swift
import ComposableArchitectureExtras

@Reducer
struct LoginReducer {
  @ObservableState
  struct State: Equatable {
    var email = ""
    var emailError: String?
  }

  enum Action: BindableAction {
    case binding(BindingAction<State>)
    case submitTapped
    case loginSucceeded
  }

  var body: some ReducerOf<Self> {
    BindingReducer()

    FormValidationReducer(
      submitAction: \.submitTapped,
      onFormValidatedAction: .loginSucceeded,
      validations: [
        FieldValidation(
          field: \.email,
          errorState: \.emailError,
          rules: [.nonEmpty(fieldName: "Email")]
        )
      ]
    )

    Reduce { state, action in
      // Business logic
    }
  }
}
```

## State Patterns

### Separate Fields Pattern

Store value and error as separate state properties:

```swift
@ObservableState
struct State: Equatable {
  var username = ""
  var usernameError: String?
  var age = 0
  var ageError: String?
}

FieldValidation(
  field: \.username,
  errorState: \.usernameError,
  rules: [.nonEmpty(fieldName: "Username")]
)
```

### ValidatableField Wrapper

Combine value and error in a single wrapper with literal initialization:

```swift
@ObservableState
struct State: Equatable {
  var username: ValidatableField<String> = ""
  var age: ValidatableField<Int> = 0
}

FieldValidation(
  field: \.username,
  rules: [.nonEmpty(fieldName: "Username")]
)
```

Supported literal types: `String`, `Int`, `Double`, `Bool`.

## Define Your Rules

### Built-in Rules

#### nonEmpty

Validates that a collection is not empty.

```swift
// Default message: "Username should not be empty"
.nonEmpty(fieldName: "Username")
```

#### length

Validates minimum length of a collection.

```swift
// Custom message required
.length(min: 8, error: "Password must be at least 8 characters")
```

#### greaterOrEqual

Validates that a comparable value meets a minimum threshold.

```swift
// Default message: "Age should be greater or equal to 18"
.greaterOrEqual(to: 18, fieldName: "Age")
```

#### isEqual

Validates exact equality.

```swift
// Default message: "Country should be US"
.isEqual(to: "US", fieldName: "Country")

// Custom message
.isEqual(to: "US", errorMessage: "Only US residents allowed")
```

#### nonOptional

Validates that an optional value is not nil.

```swift
// Custom message required
.nonOptional("Please select an option")
```

### Custom Rules

Create validation rules for any requirement:

```swift
extension ValidationRule where Value == String {
  static var validEmail: Self {
    .init(
      error: "Please enter a valid email address",
      validation: { value in
        let pattern = #"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
      }
    )
  }
}

// Usage
FieldValidation(
  field: \.email,
  errorState: \.emailError,
  rules: [.nonEmpty(fieldName: "Email"), .validEmail]
)
```

## Cross-Field Validation

Some rules depend on more than one field, for example confirming a password. Two
capabilities cover this:

- **State-level rules** (`StateValidationRule`) receive the whole form `State`
  instead of a single field value.
- **Additional triggers** (`additionalTriggers:`) revalidate a field when any
  dependent field changes, not only when its own binding changes.

Field-level `rules` run first; `stateRules` run only after all field rules pass,
so a "passwords do not match" message never hides an "is empty" message.

```swift
@ObservableState
struct State: Equatable {
  var password = ""
  var passwordError: String?
  var confirmPassword = ""
  var confirmPasswordError: String?
}

FieldValidation(
  field: \.confirmPassword,
  errorState: \.confirmPasswordError,
  rules: [.nonEmpty(fieldName: "Confirm password")],
  stateRules: [
    StateValidationRule(error: "Passwords do not match") { state in
      state.password == state.confirmPassword
    }
  ],
  additionalTriggers: [\.password]
)
```

With the `ValidatableField` wrapper, add both the wrapper and its value key path
as triggers so edits routed through either binding revalidate the field:

```swift
FieldValidation(
  field: \.confirmPassword,
  rules: [.nonEmpty(fieldName: "Confirm password")],
  stateRules: [
    StateValidationRule(error: "Passwords do not match") { state in
      state.password.value == state.confirmPassword.value
    }
  ],
  additionalTriggers: [\.password, \.password.value]
)
```

> Real-time revalidation can surface a mismatch error before the user has typed
> in the confirmation field. If undesired, gate the state rule on a `touched`
> flag in your form state — the library has no built-in touched/dirty tracking.

## Validation Behavior

- **On binding change**: the changed field is validated, plus any field that
  lists the changed key path in `additionalTriggers`
- **On submit**: All fields are validated
- **Multiple rules**: First failing field rule wins; state rules are checked only
  when all field rules pass

## Full Example

```swift
import ComposableArchitectureExtras

@Reducer
struct RegistrationReducer {
  @ObservableState
  struct State: Equatable {
    // Separate fields pattern
    var email = ""
    var emailError: String?

    // ValidatableField pattern
    var password: ValidatableField<String> = ""
    var age: ValidatableField<Int> = 0

    var selectedCountry: String?
    var countryError: String?
  }

  enum Action: BindableAction {
    case binding(BindingAction<State>)
    case submitTapped
    case registrationSucceeded
  }

  var body: some ReducerOf<Self> {
    BindingReducer()

    FormValidationReducer(
      submitAction: \.submitTapped,
      onFormValidatedAction: .registrationSucceeded,
      validations: [
        FieldValidation(
          field: \.email,
          errorState: \.emailError,
          rules: [
            .nonEmpty(fieldName: "Email"),
            .validEmail
          ]
        ),
        FieldValidation(
          field: \.password,
          rules: [
            .nonEmpty(fieldName: "Password"),
            .length(min: 8, error: "Password must be at least 8 characters")
          ]
        ),
        FieldValidation(
          field: \.age,
          rules: [
            .greaterOrEqual(to: 18, fieldName: "Age")
          ]
        ),
        FieldValidation(
          field: \.selectedCountry,
          errorState: \.countryError,
          rules: [
            .nonOptional("Please select a country")
          ]
        )
      ]
    )

    Reduce { state, action in
      switch action {
      case .binding, .submitTapped:
        return .none
      case .registrationSucceeded:
        // Handle successful registration
        return .none
      }
    }
  }
}

extension ValidationRule where Value == String {
  static var validEmail: Self {
    .init(
      error: "Please enter a valid email address",
      validation: { value in
        let pattern = #"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return value.range(of: pattern, options: .regularExpression) != nil
      }
    )
  }
}
```
