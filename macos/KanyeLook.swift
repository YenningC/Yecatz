import Foundation

struct KanyeLook: Decodable {
    let id: String
    let label: String
    let fabric: String
    let pants: String?
    let shoes: String?
    let frames: Int
    let effects: [String]

    static func load(from url: URL) throws -> [KanyeLook] {
        try JSONDecoder().decode([KanyeLook].self, from: Data(contentsOf: url))
    }

    static let wardrobe: [KanyeLook] = {
        guard let url = Bundle.main.url(forResource: "kanye-looks", withExtension: "json", subdirectory: "Wardrobe")
        else { return [] }
        return (try? load(from: url)) ?? []
    }()
}
