extension AppModel {
    func raiseFieldRejected(_ reason: String, key: String) {
        alertCenter.enqueue(AlertItem(level: .warning, text: reason, replaceKey: key))
    }
}
