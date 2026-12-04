//
//  Quiz.swift
//  BSLBuddy
//

/// Asks for signs, and checks them.
struct Quiz: Sendable {
    /// How sure the model must be, from 0 to 1.
    static let requiredConfidence = 0.8

    // J and Z are signed with movement, which the model can't recognize.
    static let questions: [String: String] = [
        "What is the ASL sign for the letter 'A'?": "a",
        "How is the letter 'B' represented in ASL?": "b",
        "Can you demonstrate the ASL sign for 'C'?": "c",
        "What does the ASL sign for 'D' look like?": "d",
        "How do you sign the letter 'E' in ASL?": "e",
        "What is the correct handshape for 'F' in ASL?": "f",
        "How do you represent the letter 'G' in ASL?": "g",
        "What is the ASL sign for the letter 'H'?": "h",
        "How do you sign the letter 'I' in ASL?": "i",
        "How is the letter 'K' signed in ASL?": "k",
        "What is the ASL handshape for the letter 'L'?": "l",
        "Can you show how to sign the letter 'M' in ASL?": "m",
        "What does the ASL sign for the letter 'N' look like?": "n",
        "How is the letter 'O' represented in ASL?": "o",
        "What is the ASL sign for the letter 'P'?": "p",
        "How do you form the letter 'Q' in ASL?": "q",
        "What is the handshape for 'R' in ASL?": "r",
        "How do you sign the letter 'S' in ASL?": "s",
        "What does the ASL sign for 'T' look like?": "t",
        "How is the letter 'U' represented in ASL?": "u",
        "What is the ASL sign for the letter 'V'?": "v",
        "How do you sign the letter 'W' in ASL?": "w",
        "What is the ASL representation for 'X'?": "x",
        "How is the letter 'Y' signed in ASL?": "y"
    ]

    /// The text to show.
    private(set) var prompt = ""
    /// The sign that answers the question, or `nil` if there's no question to answer.
    private(set) var answer: String?

    init() {
        askNext()
    }

    mutating func askNext() {
        let question = Self.questions.filter { $0.key != prompt }.randomElement()
        prompt = question?.key ?? ""
        answer = question?.value
    }

    /// Returns whether the sign answers the question. If it does, there's nothing to answer until `askNext()`.
    mutating func submit(label: String, confidence: Double) -> Bool {
        guard let answer, label.lowercased() == answer, confidence >= Self.requiredConfidence else { return false }
        self.answer = nil
        prompt = "Correct answer ✅"
        return true
    }
}
