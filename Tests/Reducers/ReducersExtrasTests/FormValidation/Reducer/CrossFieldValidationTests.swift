import ComposableArchitecture
import Testing

@testable import FormValidation

@Reducer
private struct CrossFieldTestReducer {
  @ObservableState
  struct State: Equatable {
    var password = ""
    var passwordError: String?
    var confirmPassword = ""
    var confirmPasswordError: String?
  }

  enum Action: BindableAction {
    case binding(BindingAction<State>)
    case submitTapped
    case succeeded
  }

  var body: some ReducerOf<Self> {
    BindingReducer()

    FormValidationReducer(
      submitAction: \.submitTapped,
      onFormValidatedAction: .succeeded,
      validations: [
        FieldValidation(
          field: \.password,
          errorState: \.passwordError,
          rules: [
            .nonEmpty(fieldName: "Password"),
            .length(min: 8, error: "Password must be at least 8 characters"),
          ]
        ),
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
        ),
      ]
    )
  }
}

@Reducer
private struct CrossFieldValidatableTestReducer {
  @ObservableState
  struct State: Equatable {
    var password: ValidatableField<String> = ""
    var confirmPassword: ValidatableField<String> = ""
  }

  enum Action: BindableAction {
    case binding(BindingAction<State>)
    case submitTapped
    case succeeded
  }

  var body: some ReducerOf<Self> {
    BindingReducer()

    FormValidationReducer(
      submitAction: \.submitTapped,
      onFormValidatedAction: .succeeded,
      validations: [
        FieldValidation(
          field: \.password,
          rules: [.nonEmpty(fieldName: "Password")]
        ),
        FieldValidation(
          field: \.confirmPassword,
          rules: [.nonEmpty(fieldName: "Confirm password")],
          stateRules: [
            StateValidationRule(error: "Passwords do not match") { state in
              state.password.value == state.confirmPassword.value
            }
          ],
          additionalTriggers: [\.password, \.password.value]
        ),
      ]
    )
  }
}

@Suite("CrossFieldValidation")
@MainActor
struct CrossFieldValidationTests {

  @Test func `confirmPassword shows mismatch error when values differ`() async {
    let store = TestStore(initialState: CrossFieldTestReducer.State()) {
      CrossFieldTestReducer()
    }

    await store.send(.binding(.set(\.confirmPassword, "secret12"))) {
      $0.confirmPassword = "secret12"
      $0.confirmPasswordError = "Passwords do not match"
    }
  }

  @Test func `changing password clears mismatch when values become equal`() async {
    let store = TestStore(initialState: CrossFieldTestReducer.State()) {
      CrossFieldTestReducer()
    }

    await store.send(.binding(.set(\.confirmPassword, "secret12"))) {
      $0.confirmPassword = "secret12"
      $0.confirmPasswordError = "Passwords do not match"
    }

    await store.send(.binding(.set(\.password, "secret12"))) {
      $0.password = "secret12"
      $0.confirmPasswordError = nil
    }
  }

  @Test func `submit validates all fields and populates errors`() async {
    let store = TestStore(initialState: CrossFieldTestReducer.State()) {
      CrossFieldTestReducer()
    }

    await store.send(.submitTapped) {
      $0.passwordError = "Password should not be empty"
      $0.confirmPasswordError = "Confirm Password should not be empty"
    }
  }

  @Test func `ValidatableField confirmPassword revalidates on password value change`() async {
    let store = TestStore(initialState: CrossFieldValidatableTestReducer.State()) {
      CrossFieldValidatableTestReducer()
    }

    await store.send(.binding(.set(\.confirmPassword.value, "secret12"))) {
      $0.confirmPassword.value = "secret12"
      $0.confirmPassword.errorText = "Passwords do not match"
    }

    await store.send(.binding(.set(\.password.value, "secret12"))) {
      $0.password.value = "secret12"
      $0.confirmPassword.errorText = nil
    }
  }
}
