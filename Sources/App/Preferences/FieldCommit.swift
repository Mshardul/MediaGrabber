enum FieldCommit<Value: Equatable>: Equatable {
    case accepted(Value)
    case rejected(reason: String)
}
