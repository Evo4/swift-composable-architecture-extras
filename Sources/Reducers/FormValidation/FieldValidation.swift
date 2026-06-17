import Foundation

public struct FieldValidation<State> {
  private let triggerBindings: [PartialKeyPath<State>]
  private let _validate: (inout State) -> Bool

  private init<FieldType>(
    triggerBindings: [PartialKeyPath<State>],
    field: KeyPath<State, FieldType>,
    errorState: WritableKeyPath<State, String?>,
    rules: [ValidationRule<FieldType>],
    stateRules: [StateValidationRule<State>]
  ) {
    self.triggerBindings = triggerBindings

    self._validate = { state in
      let value = state[keyPath: field]
      let validationError = rules.validate(value) ?? stateRules.validate(state)

      state[keyPath: errorState] = validationError

      return validationError == nil
    }
  }

  @discardableResult
  public func validate(state: inout State) -> Bool {
    _validate(&state)
  }

  func isTriggered(by binding: PartialKeyPath<State>?) -> Bool {
    guard let binding else { return false }
    return triggerBindings.contains { $0 == binding }
  }
}

extension FieldValidation {
  public init<Value>(
    field: WritableKeyPath<State, Value>,
    errorState: WritableKeyPath<State, String?>,
    rules: [ValidationRule<Value>],
    stateRules: [StateValidationRule<State>] = [],
    additionalTriggers: [PartialKeyPath<State>] = []
  ) {
    let triggerBindings: [PartialKeyPath<State>] = [field] + additionalTriggers

    self.init(
      triggerBindings: triggerBindings,
      field: field,
      errorState: errorState,
      rules: rules,
      stateRules: stateRules
    )
  }

  public init<Value>(
    field: WritableKeyPath<State, ValidatableField<Value>>,
    rules: [ValidationRule<Value>],
    stateRules: [StateValidationRule<State>] = [],
    additionalTriggers: [PartialKeyPath<State>] = []
  ) {
    let triggerBindings: [PartialKeyPath<State>] =
      [field, field.appending(path: \.value)] + additionalTriggers

    self.init(
      triggerBindings: triggerBindings,
      field: field.appending(path: \.value),
      errorState: field.appending(path: \.errorText),
      rules: rules,
      stateRules: stateRules
    )
  }
}
