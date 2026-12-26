import SwiftUI
struct Item: Codable, Identifiable, Equatable { var id = UUID(); var cat: String }
final class Store: ObservableObject {
    @Published var items: [Item] = []
    private let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    private var meta: URL { dir.appendingPathComponent("items.json") }
    private func url(_ i: Item) -> URL { dir.appendingPathComponent("\(i.id).jpg") }
    init() {
        if let d = try? Data(contentsOf: meta), let i = try? JSONDecoder().decode([Item].self, from: d) { items = i }
    }
    func list(_ c: String) -> [Item] { items.filter { $0.cat == c } }
    func add(_ img: UIImage, cat: String) {
        let it = Item(cat: cat)
        let s = min(1, 800 / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * s, height: img.size.height * s)
        let r = UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        try? r.jpegData(compressionQuality: 0.8)?.write(to: url(it))
        items.append(it); save()
    }
    func remove(_ it: Item) {
        try? FileManager.default.removeItem(at: url(it))
        items.removeAll { $0.id == it.id }; save()
    }
    func image(_ it: Item) -> UIImage? { UIImage(contentsOfFile: url(it).path) }
    private func save() { if let d = try? JSONEncoder().encode(items) { try? d.write(to: meta) } }
}
