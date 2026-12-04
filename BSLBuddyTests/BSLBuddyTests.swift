//
//  BSLBuddyTests.swift
//  BSLBuddy
//

import Foundation
import Testing

@testable import ASLBuddy

struct QuizTests {
    @Test func startsWithAQuestion() {
        let quiz = Quiz()
        #expect(Quiz.questions[quiz.prompt] == quiz.answer)
        #expect(quiz.answer != nil)
    }

    @Test func onlyTheRightSignIsCorrect() throws {
        var quiz = Quiz()
        let answer = try #require(quiz.answer)
        let wrongSign = answer == "a" ? "b" : "a"

        for label in [wrongSign, ""] {
            let isCorrect = quiz.submit(label: label, confidence: 1)
            #expect(!isCorrect)
        }
        #expect(quiz.answer == answer)

        let isCorrect = quiz.submit(label: answer.uppercased(), confidence: 0.8)
        #expect(isCorrect)
        #expect(quiz.answer == nil)
    }

    @Test func unsureSignsDontCount() throws {
        var quiz = Quiz()
        let answer = try #require(quiz.answer)
        let isCorrect = quiz.submit(label: answer, confidence: 0.79)
        #expect(!isCorrect)
    }

    @Test func aQuestionIsAnsweredOnce() throws {
        var quiz = Quiz()
        let answer = try #require(quiz.answer)
        let first = quiz.submit(label: answer, confidence: 1)
        let second = quiz.submit(label: answer, confidence: 1)
        #expect(first)
        #expect(!second)

        quiz.askNext()
        #expect(quiz.answer != nil)
    }
}

struct HandPoseMLModelTests {
    @Test func theBuiltInModelRecognizesEveryAnswer() async throws {
        let model = try #require(await HandPoseMLModel.loadDefault())
        let labels = try #require(model.mlModel.modelDescription.classLabels as? [String])
        #expect(Set(Quiz.questions.values).isSubset(of: labels))
    }

    @Test func confidenceIsTheLabelsProbability() {
        let prediction = HandPosePrediction(joints: [], label: "a", probabilities: ["a": 0.51, "b": 0.49])
        #expect(prediction.confidence == 0.51)
        #expect(HandPosePrediction.noHand.confidence == 0)
    }
}
