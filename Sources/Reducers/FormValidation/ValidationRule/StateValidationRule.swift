import Foundation

public struct StateValidationRule<State> {
  let errorMessage: String
  let validation: (State) -> Bool

  public init(
    error: String,
    validation: @escaping (State) -> Bool
  ) {
    self.errorMessage = error
    self.validation = validation
  }

  public func validate(_ state: State) -> Bool {
    validation(state)
  }
}
