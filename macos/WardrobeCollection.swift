import Foundation

struct WardrobeLook: Decodable {
    let id: String
    let label: String
    let fabric: String
    let sleeves: String?
    // Two-pixel bands in order from the sleeve toward the paw, shared by all poses.
    let cuffBands: [String]?
    let pants: String?
    let shoes: String?
    let gloves: String?
    let frames: Int
    let effects: [String]
}

struct WardrobeCollection {
    let title: String
    let looks: [WardrobeLook]

    static func load(from directory: URL) throws -> [Self] {
        struct Entry: Decodable { let title: String; let file: String }
        let decoder = JSONDecoder()
        let index = try Data(contentsOf: directory.appendingPathComponent("collections.json"))
        return try decoder.decode([Entry].self, from: index).map { entry in
            let data = try Data(contentsOf: directory.appendingPathComponent(entry.file))
            return Self(title: entry.title, looks: try decoder.decode([WardrobeLook].self, from: data))
        }
    }

    static let bundled: [Self] = {
        guard let resources = Bundle.main.resourceURL else { return [] }
        return (try? load(from: resources.appendingPathComponent("Wardrobe"))) ?? []
    }()
    static let allLooks = bundled.flatMap(\.looks)
}
