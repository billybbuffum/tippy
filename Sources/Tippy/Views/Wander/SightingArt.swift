import SwiftUI
import TippyWander

/// The sightings' pixel art (spec 13), drawn in code as string bitmaps, one
/// character per art pixel ('.' is transparent), until spec 05 draws them.
/// Original art, like everything in Tippy.
enum SightingArt {
    static func rows(for sightingID: String) -> [String] {
        sprites[sightingID] ?? sprites["spot-shore-frog"] ?? []
    }

    /// The tuft of grass a sighting peeks out of until she spots it.
    static let tuft = [
        "..o....o...o....",
        ".ogo..ogo.ogo.o.",
        ".ogo.oglo.ogoogo",
        "oglgooglgoogoglo",
        "oggggoggggoggggo",
        "ogGggggGgggGgggo",
        "ogGGgggGGggGGggo",
        "oooooooooooooooo",
    ]

    static let palette: [Character: Color] = [
        "o": Color(red: 74 / 255, green: 42 / 255, blue: 74 / 255),
        "k": Color(red: 30 / 255, green: 20 / 255, blue: 30 / 255),
        "w": Color(red: 250 / 255, green: 244 / 255, blue: 226 / 255),
        "c": Color(red: 236 / 255, green: 220 / 255, blue: 184 / 255),
        "g": Color(red: 120 / 255, green: 176 / 255, blue: 84 / 255),
        "G": Color(red: 72 / 255, green: 128 / 255, blue: 64 / 255),
        "l": Color(red: 176 / 255, green: 214 / 255, blue: 112 / 255),
        "b": Color(red: 150 / 255, green: 100 / 255, blue: 60 / 255),
        "B": Color(red: 104 / 255, green: 66 / 255, blue: 44 / 255),
        "n": Color(red: 214 / 255, green: 160 / 255, blue: 96 / 255),
        "y": Color(red: 244 / 255, green: 200 / 255, blue: 72 / 255),
        "Y": Color(red: 206 / 255, green: 146 / 255, blue: 48 / 255),
        "r": Color(red: 214 / 255, green: 92 / 255, blue: 84 / 255),
        "R": Color(red: 160 / 255, green: 56 / 255, blue: 60 / 255),
        "s": Color(red: 168 / 255, green: 168 / 255, blue: 176 / 255),
        "S": Color(red: 116 / 255, green: 116 / 255, blue: 132 / 255),
        "t": Color(red: 92 / 255, green: 170 / 255, blue: 176 / 255),
        "u": Color(red: 110 / 255, green: 150 / 255, blue: 220 / 255),
        "p": Color(red: 236 / 255, green: 150 / 255, blue: 170 / 255),
        "v": Color(red: 170 / 255, green: 120 / 255, blue: 200 / 255),
        "V": Color(red: 120 / 255, green: 80 / 255, blue: 160 / 255),
        "e": Color(red: 60 / 255, green: 140 / 255, blue: 130 / 255),
    ]

    private static let sprites: [String: [String]] = [
        "spot-shore-frog": [
            "..oo....oo..",
            ".owwo..owwo.",
            ".owko..okwo.",
            "oggggooggggo",
            "oggggggggggo",
            "ogGGGGGGGGgo",
            ".ollggggllo.",
            "..oooooooo..",
        ],
        "spot-shore-snail": [
            "....oooo....",
            "...obbbbo...",
            "..obnnnnbo..",
            "..obnoonbo..",
            "o.obnnobbo..",
            "ko.obbbbo...",
            "occoooooo...",
            "occcccccccoo",
            ".oooooooooo.",
        ],
        "spot-reeds-duckling": [
            "...oooo.....",
            "..oyyyyo....",
            "..oykyyoo...",
            ".ooyyyyonno.",
            "..oyyyyoooo.",
            ".oyyyyyyyo..",
            "oyyyYyyyyyo.",
            "oyYYYyyyyyo.",
            ".oyyyyyyyo..",
            "..ooooooo...",
        ],
        "spot-reeds-wren": [
            ".....ooo....",
            "....obbbo...",
            "...obkbbbo..",
            "..oobbbbbo..",
            ".onobcccbbo.",
            "..oocccbbbo.",
            "...occcbBbbo",
            "....ooobBBbo",
            "......o.oooo",
            "......o.....",
        ],
        "spot-willow-ladybird": [
            ".....oo.....",
            "....okko....",
            "...oorroo...",
            "..orrkrrro..",
            "..orkrrkro..",
            "..orrrkrro..",
            "..orkrrkro..",
            "...orrrro...",
            "....oooo....",
        ],
        "spot-willow-squirrel": [
            ".oo.........",
            "obbo...oo...",
            "obnbo.obo...",
            "obnnbobbo...",
            "obnnbbkbbo..",
            "obnnbbbbbo..",
            ".obnobbbbo..",
            "..obobccbo..",
            "..ooboYbbo..",
            "...obYYbbo..",
            "....oooooo..",
        ],
        "spot-woods-beetle": [
            "..o....o....",
            "...o..o.....",
            "...oooo.....",
            "..oeeeeo....",
            ".oeteetteo..",
            ".oetteteeo..",
            ".oeeettteo..",
            ".oeteeeteo..",
            "..oeeteeo...",
            "...oooooo...",
        ],
        "spot-woods-mouse": [
            ".oo..oo.....",
            "opBoopBo....",
            "oppooppo....",
            ".osssso.....",
            "oskssksso...",
            "ossspsssso..",
            ".ossssssso..",
            "..osccssso..",
            "..oooooooooo",
        ],
        "spot-glade-rabbit": [
            "..o..o......",
            ".oco.oco....",
            ".oco.oco....",
            ".oco.oco....",
            "..occccco...",
            ".occkcckco..",
            ".occcpcccoo.",
            "..occccccwwo",
            "..occccccwwo",
            "...ooooooo..",
        ],
        "spot-glade-butterfly": [
            "oo......oo..",
            "ovvo.o.ovvo.",
            "ovyvoooovyvo",
            "ovvvvokvvvvo",
            ".ovvvoovvvo.",
            "..oVVooVVo..",
            "..oVyooyVo..",
            "...ooo.oo...",
        ],
        "spot-meadow-bee": [
            ".....oo.oo..",
            "....owwowwo.",
            "..oooowwoo..",
            ".okyykyyko..",
            "okkyykyykYo.",
            "okyykyykyYoo",
            ".okyykyyko..",
            "..ooooooo...",
        ],
        "spot-meadow-lark": [
            "...oooo.....",
            "..obnnno....",
            ".nobknnno...",
            "nnonnnnnno..",
            "..onccnnnno.",
            "..occcnBnnno",
            "...occnBBnno",
            "....ooonBBoo",
            "......o.oo..",
        ],
    ]
}

/// A string bitmap drawn to fill its frame, keeping square art pixels and
/// standing on the frame's bottom edge.
struct PixelBitmap: View {
    let rows: [String]
    var palette: [Character: Color] = SightingArt.palette

    var body: some View {
        Canvas { context, size in
            let columns = rows.map(\.count).max() ?? 0
            guard columns > 0, !rows.isEmpty else { return }
            let cell = min(size.width / CGFloat(columns), size.height / CGFloat(rows.count))
            let left = (size.width - cell * CGFloat(columns)) / 2
            let top = size.height - cell * CGFloat(rows.count)
            for (y, row) in rows.enumerated() {
                for (x, character) in row.enumerated() {
                    guard let color = palette[character] else { continue }
                    let rect = CGRect(x: left + CGFloat(x) * cell, y: top + CGFloat(y) * cell, width: cell + 0.3, height: cell + 0.3)
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// One sighting's creature.
struct SightingSprite: View {
    let sighting: Sighting

    var body: some View {
        PixelBitmap(rows: SightingArt.rows(for: sighting.id))
    }
}
