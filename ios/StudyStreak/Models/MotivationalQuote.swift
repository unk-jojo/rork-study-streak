import Foundation

nonisolated struct MotivationalQuote: Sendable {
    let text: String
    let author: String

    static let quotes: [MotivationalQuote] = [
        MotivationalQuote(text: "The secret of getting ahead is getting started.", author: "Mark Twain"),
        MotivationalQuote(text: "It does not matter how slowly you go as long as you do not stop.", author: "Confucius"),
        MotivationalQuote(text: "Education is the most powerful weapon which you can use to change the world.", author: "Nelson Mandela"),
        MotivationalQuote(text: "The beautiful thing about learning is that nobody can take it away from you.", author: "B.B. King"),
        MotivationalQuote(text: "Study hard what interests you the most in the most undisciplined, irreverent and original manner possible.", author: "Richard Feynman"),
        MotivationalQuote(text: "The more that you read, the more things you will know. The more that you learn, the more places you'll go.", author: "Dr. Seuss"),
        MotivationalQuote(text: "Success is the sum of small efforts, repeated day in and day out.", author: "Robert Collier"),
        MotivationalQuote(text: "The expert in anything was once a beginner.", author: "Helen Hayes"),
        MotivationalQuote(text: "Learning is not attained by chance, it must be sought for with ardor and attended to with diligence.", author: "Abigail Adams"),
        MotivationalQuote(text: "The capacity to learn is a gift; the ability to learn is a skill; the willingness to learn is a choice.", author: "Brian Herbert"),
        MotivationalQuote(text: "Live as if you were to die tomorrow. Learn as if you were to live forever.", author: "Mahatma Gandhi"),
        MotivationalQuote(text: "The only way to do great work is to love what you do.", author: "Steve Jobs"),
    ]

    static var dailyQuote: MotivationalQuote {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return quotes[dayOfYear % quotes.count]
    }
}
