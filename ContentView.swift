import SwiftUI
import PhotosUI

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var weather: Weather
    @AppStorage("kind") var kind = "pants"
    @AppStorage("hood") var useHood = false
    @State var showCloset = false
    var cold: Bool { (weather.temp ?? 100) < 60 }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                Text("LUDICROUS").font(.system(size: 22, weight: .heavy)).tracking(3)
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    Text(weather.temp.map { "\(Int($0.rounded()))°" } ?? "--°").font(.system(size: 44, weight: .light))
                    if cold {
                        HStack {
                            Text("add hoodie?").font(.footnote)
                            chip("Y", useHood) { useHood = true }
                            chip("N", !useHood) { useHood = false }
                        }
                    }
                }
            }.padding(.horizontal, 18).padding(.top, 8)

            if cold && useHood { LayerRow(label: "HOODIE", cat: "hoodie") }
            LayerRow(label: "1 · SHIRT", cat: "shirt")
            ZStack(alignment: .topTrailing) {
                LayerRow(label: "2 · BOTTOMS", cat: kind).id(kind)
                Picker("", selection: $kind) {
                    Text("Pants").tag("pants"); Text("Shorts").tag("shorts")
                }.pickerStyle(.segmented).frame(width: 150).padding(6)
            }
            LayerRow(label: "3 · SHOES", cat: "shoes")

            Button("+ Closet") { showCloset = true }
                .padding(.horizontal, 20).padding(.vertical, 10)
                .background(Color(white: 0.12)).clipShape(Capsule()).padding(10)
        }
        .background(Color.black)
        .sheet(isPresented: $showCloset) { ClosetView().environmentObject(store) }
    }

    func chip(_ t: String, _ on: Bool, _ a: @escaping () -> Void) -> some View {
        Button(t, action: a).font(.footnote.bold())
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(on ? Color.white : Color.clear).foregroundColor(on ? .black : .white)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white, lineWidth: 1.5))
    }
}

struct LayerRow: View {
    let label: String
    let cat: String
    @EnvironmentObject var store: Store
    @State var sel = 0
    var body: some View {
        let items = store.list(cat)
        HStack(spacing: 0) {
            arrow("chevron.left") { if !items.isEmpty { sel = (sel - 1 + items.count) % items.count } }
            ZStack(alignment: .topLeading) {
                if items.isEmpty {
                    Text("No \(cat) yet. Add in Closet").foregroundColor(.gray).font(.footnote)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    TabView(selection: $sel) {
                        ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                            if let ui = store.image(it) {
                                Image(uiImage: ui).resizable().scaledToFit().padding(.vertical, 14).tag(i)
                            }
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .never))
                }
                Text(label).font(.system(size: 10)).tracking(2).foregroundColor(.gray).padding(4)
            }
            arrow("chevron.right") { if !items.isEmpty { sel = (sel + 1) % items.count } }
        }
        .frame(maxHeight: .infinity)
        .onChange(of: items.count) { n in if sel >= n { sel = 0 } }
    }
    func arrow(_ name: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { Image(systemName: name).font(.title).frame(width: 44).frame(maxHeight: .infinity) }
            .foregroundColor(.white)
    }
}

struct ClosetView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var cat = "shirt"
    @State var picks: [PhotosPickerItem] = []
    @State var showCam = false
    let cats = [("shirt","Shirts"),("pants","Pants"),("shorts","Shorts"),("shoes","Shoes"),("hoodie","Hoodies")]
    var body: some View {
        NavigationView {
            ScrollView {
                Picker("", selection: $cat) { ForEach(cats, id: \.0) { Text($0.1).tag($0.0) } }
                    .pickerStyle(.menu).padding(.top)
                HStack {
                    Button("Take photo") { showCam = true }
                    PhotosPicker(selection: $picks, matching: .images) { Text("Choose photos") }
                }.buttonStyle(.borderedProminent).tint(.white).foregroundColor(.black)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(store.list(cat)) { it in
                        ZStack(alignment: .topTrailing) {
                            if let ui = store.image(it) {
                                Image(uiImage: ui).resizable().scaledToFill()
                                    .frame(minHeight: 100).aspectRatio(1, contentMode: .fit).clipped().cornerRadius(8)
                            }
                            Button { store.remove(it) } label: {
                                Image(systemName: "xmark.circle.fill").padding(4)
                            }.foregroundColor(.white)
                        }
                    }
                }.padding()
            }
            .navigationTitle("Closet").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
            .onChange(of: picks) { new in
                Task {
                    for p in new {
                        if let d = try? await p.loadTransferable(type: Data.self), let ui = UIImage(data: d) {
                            await MainActor.run { store.add(ui, cat: cat) }
                        }
                    }
                    picks = []
                }
            }
            .fullScreenCover(isPresented: $showCam) { CameraPicker { store.add($0, cat: cat) }.ignoresSafeArea() }
        }.preferredColorScheme(.dark)
    }
}
