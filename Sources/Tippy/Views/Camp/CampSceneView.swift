import SwiftUI
import TippyRewards
import TippyModeration

/// The pond camp: the background, her decorations wherever she put them, the
/// pet at its spot (with a companion beside it) and the nest, all drawn back to
/// front by depth (lower is nearer). In decorate mode (spec 09) every
/// decoration can be dragged to a new place or tapped for its options, the
/// ground can be tapped to place something there, and the strand routes show
/// as dashed lines with a button each. The pet and the nest come from the
/// caller, so the Wander decides what they are.
struct CampSceneView<Pet: View, Nest: View, Companion: View>: View {
    let isDusk: Bool
    let decorating: Bool
    /// The kind of the item waiting to be placed, if any.
    let placingKind: SlotKind?
    /// Whether the strand routes show in decorate mode (she owns a strand).
    var showsRoutes = false
    let onTapItem: (CatalogItem) -> Void
    let onTapGround: (CampPoint) -> Void
    let onTapRoute: (String) -> Void
    let onMoveItem: (CatalogItem, CampPoint) -> Void
    /// The switch on a strand's post was tapped: open its light settings.
    var onTapLights: (CatalogItem) -> Void = { _ in }
    /// Today, for whether a growing decoration is thirsty (spec 10).
    var today: LocalDate?
    /// The watering can over a thirsty plant was tapped.
    var onWater: (CatalogItem) -> Void = { _ in }
    var scale: CampLayout.Scale = .framed
    /// Whether a second pet is out (spec 08): the lead steps aside for it.
    var hasCompanion = false
    @ViewBuilder let pet: () -> Pet
    @ViewBuilder let nest: () -> Nest
    @ViewBuilder let companion: () -> Companion

    @Environment(RewardsModel.self) private var rewards
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let leans = rewards.willowLeans
            let placed = rewards.placed
                .map { Entry(item: $0.item, spot: $0.spot) }
                .sorted { CampLayout.depth(for: $0.spot) < CampLayout.depth(for: $1.spot) }
            let lead = hasCompanion ? CampLayout.petWithCompanion : CampLayout.pet
            ZStack(alignment: .topLeading) {
                background(width)
                if decorating {
                    ground(width)
                }
                ForEach(placed.filter { CampLayout.depth(for: $0.spot) < lead.y }) { entry in
                    decoration(entry.item, at: entry.spot, width, lean: leans[entry.item.id])
                }
                ForEach(arches.filter { $0.depth < lead.y }) { arch in archView(arch, width) }
                nest()
                    .frame(width: scale.nest * width, height: scale.nest * width)
                    .position(x: CampLayout.nest.x * width, y: CampLayout.nest.y * width)
                pet()
                    .frame(width: scale.pet * width, height: scale.pet * width)
                    .position(x: lead.x * width, y: lead.y * width)
                if hasCompanion {
                    companion()
                        .frame(width: scale.companion * width, height: scale.companion * width)
                        .position(x: CampLayout.companion.x * width, y: CampLayout.companion.y * width)
                }
                ForEach(placed.filter { CampLayout.depth(for: $0.spot) >= lead.y }) { entry in
                    decoration(entry.item, at: entry.spot, width, lean: leans[entry.item.id])
                }
                ForEach(arches.filter { $0.depth >= lead.y }) { arch in archView(arch, width) }
                if decorating && (showsRoutes || placingKind == .strand) {
                    ForEach(CampCatalog.routes) { route in routeTarget(route.id, width) }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clippedToWindow(scale == .framed)
    }

    @ViewBuilder
    private func background(_ width: CGFloat) -> some View {
        let path = isDusk && SpriteLibrary.image("Camp/pond-background-dusk") != nil ? "Camp/pond-background-dusk" : "Camp/pond-background"
        if SpriteLibrary.image(path) != nil {
            SpriteImage(path: path)
                .frame(width: width, height: width)
                .accessibilityHidden(true)
        } else {
            ZStack {
                Rectangle().fill(Color.green.opacity(0.35))
                Ellipse()
                    .fill(Color.teal.opacity(0.6))
                    .frame(width: CampLayout.pondSize.width * width, height: CampLayout.pondSize.height * width)
                    .position(x: CampLayout.pondCenter.x * width, y: CampLayout.pondCenter.y * width)
            }
            .frame(width: width, height: width)
            .accessibilityHidden(true)
        }
    }

    /// Grown willows arched together (spec 10), with where they stand.
    private struct Arch: Identifiable {
        let left: CatalogItem
        let right: CatalogItem
        let leftPoint: CampPoint
        let rightPoint: CampPoint
        var id: String { "\(left.id)-\(right.id)" }
        /// Drawn at the nearer tree's depth.
        var depth: CGFloat { max(leftPoint.fractionY, rightPoint.fractionY) }
    }

    private var arches: [Arch] {
        rewards.willowArches.compactMap { arch in
            guard let left = CampCatalog.item(arch.left), let right = CampCatalog.item(arch.right),
                  case .point(let leftPoint) = rewards.spot(of: arch.left),
                  case .point(let rightPoint) = rewards.spot(of: arch.right) else { return nil }
            return Arch(left: left, right: right, leftPoint: leftPoint, rightPoint: rightPoint)
        }
    }

    private func archView(_ arch: Arch, _ width: CGFloat) -> some View {
        // Drawn over the camp square and a band above it: willows on the far
        // bank reach over the top edge, and the arch rises higher still.
        let headroom = WillowArchCanopy.headroomFraction * width
        return WillowArchCanopy(
            left: CGPoint(x: arch.leftPoint.fractionX * width, y: arch.leftPoint.fractionY * width),
            right: CGPoint(x: arch.rightPoint.fractionX * width, y: arch.rightPoint.fractionY * width),
            treeSize: scale.size(for: arch.left.id) * width,
            headroom: headroom
        )
        .frame(width: width, height: width + headroom)
        .position(x: width / 2, y: (width - headroom) / 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Willow arch")
        .accessibilityIdentifier("camp-arch-\(arch.id)")
    }

    /// A placed decoration, for the scene's lists.
    private struct Entry: Identifiable {
        let item: CatalogItem
        let spot: CampSpot
        var id: String { item.id }
    }

    /// In decorate mode, the ground takes a tap: place something there.
    private func ground(_ width: CGFloat) -> some View {
        Color.clear
            .frame(width: width, height: width)
            .contentShape(Rectangle())
            .gesture(SpatialTapGesture().onEnded { tap in
                onTapGround(CampPoint(fractionX: tap.location.x / width, fractionY: tap.location.y / width))
            })
            .accessibilityElement()
            .accessibilityLabel("The camp")
            .accessibilityHint("Tap a spot to place something there")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onTapGround(CampPoint(x: 20, y: 40)) }
            .accessibilityIdentifier("camp-ground")
    }

    @ViewBuilder
    private func decoration(_ item: CatalogItem, at spot: CampSpot, _ width: CGFloat, lean: WillowLean? = nil) -> some View {
        switch spot {
        case .route(let routeID):
            if let route = CampLayout.strand(for: routeID) {
                let settings = rewards.lights(for: item.id)
                // String lights hang along their whole route, across the scene.
                StringLightsStrand(route: route, isDusk: isDusk, animates: MotionAllowed(reduceMotion: reduceMotion).value, settings: settings)
                    .frame(width: width, height: width)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(item.name), \(CampLayout.label(forRoute: routeID).lowercased())")
                    .accessibilityValue(settings.spoken)
                    .accessibilityIdentifier("camp-item-\(item.id)")
                    .position(x: width / 2, y: width / 2)
                if !decorating {
                    LightSwitch(isOn: settings.isLit(atDusk: isDusk)) { onTapLights(item) }
                        .frame(width: 40, height: 44)
                        .position(x: route.from.x * width, y: (route.from.y + route.postHeight * 0.45) * width)
                }
            }
        case .point(let point):
            let growth: PlantGrowth? = CampCatalog.grows(item.id) ? rewards.growth(of: item.id) : nil
            let fullSize = scale.size(for: item.id) * width
            let shift = growth.map { CampLayout.groundShift(for: $0.stage, treeSize: fullSize) } ?? 0
            PlacedDecoration(
                item: item,
                point: point,
                size: fullSize * (growth?.stage.sizeFactor ?? 1),
                width: width,
                groundShift: shift,
                decorating: decorating && placingKind == nil,
                animates: MotionAllowed(reduceMotion: reduceMotion).value,
                growth: growth,
                lean: lean,
                onTap: { onTapItem(item) },
                onMove: { onMoveItem(item, $0) }
            )
            if let growth, !decorating, let today, growth.isThirsty(on: today) {
                let size = fullSize * growth.stage.sizeFactor
                WateringCanButton { onWater(item) }
                    .accessibilityLabel("Water the \(item.name.lowercased())")
                    .accessibilityIdentifier("water-\(item.id)-button")
                    .position(x: point.fractionX * width + size * 0.35, y: point.fractionY * width + shift - size * 0.45 - 10)
            }
        }
    }

    private func routeTarget(_ routeID: String, _ width: CGFloat) -> some View {
        let point = CampLayout.routeTarget(routeID)
        let size = scale.slotTarget * width
        let fits = placingKind == nil || placingKind == .strand
        let occupant = rewards.item(onRoute: routeID)
        return ZStack {
            if let route = CampLayout.strand(for: routeID), fits {
                // A route shows where the wire would hang.
                strandPreview(route, width)
            }
            Button {
                onTapRoute(routeID)
            } label: {
                Circle()
                    .fill(Color.white.opacity(fits ? 0.22 : 0.05))
                    .overlay(Circle().strokeBorder(Color.white.opacity(fits ? 0.95 : 0.3), style: StrokeStyle(lineWidth: 2, dash: [5, 4])))
                    .frame(width: size, height: size)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(!fits)
            .accessibilityLabel("\(CampLayout.label(forRoute: routeID)), \(occupant?.name ?? "empty")")
            .accessibilityIdentifier("camp-slot-\(routeID)")
            .position(x: point.x * width, y: point.y * width)
        }
        .frame(width: width, height: width)
    }

    private func strandPreview(_ route: StrandRoute, _ width: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: route.from.x * width, y: route.from.y * width))
            for index in 1...24 {
                let p = route.point(at: CGFloat(index) / 24)
                path.addLine(to: CGPoint(x: p.x * width, y: p.y * width))
            }
        }
        .stroke(Color.white.opacity(0.8), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 5]))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// The framed camp is a rounded window; the full-screen world isn't
    /// clipped, so what stands near its edges (a willow's crown over the
    /// treeline) is drawn whole.
    @ViewBuilder
    func clippedToWindow(_ isWindow: Bool) -> some View {
        if isWindow {
            clipShape(RoundedRectangle(cornerRadius: 24))
        } else {
            self
        }
    }
}

/// One decoration standing at its point. In decorate mode it shows a dashed
/// ring, follows a drag and is placed where it's dropped (the rules nudge it
/// if that's not allowed), takes a tap for its options, and offers VoiceOver
/// actions to nudge it a few pixels at a time.
private struct PlacedDecoration: View {
    let item: CatalogItem
    let point: CampPoint
    let size: CGFloat
    let width: CGFloat
    /// How far below its point it's drawn: a growing plant stands where the
    /// grown tree will (`CampLayout.groundShift`).
    var groundShift: CGFloat = 0
    let decorating: Bool
    let animates: Bool
    /// For a growing decoration: how far it has come.
    var growth: PlantGrowth?
    /// For a willow reaching for another: which way it leans.
    var lean: WillowLean?
    let onTap: () -> Void
    let onMove: (CampPoint) -> Void

    @GestureState private var drag: CGSize = .zero

    var body: some View {
        let center = CGPoint(x: point.fractionX * width, y: point.fractionY * width + groundShift)
        ZStack {
            if decorating {
                Circle()
                    .fill(Color.white.opacity(drag == .zero ? 0.12 : 0.25))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 2, dash: [5, 4])))
                    .frame(width: size * 0.8, height: size * 0.8)
            }
            if let growth {
                GrowingPlant(item: item, stage: growth.stage, animates: (animates || UISmokeMode.pulsesWillows) && !decorating, lean: lean)
                    .frame(width: size, height: size)
            } else {
                DecorationSprite(item: item, animates: animates && !decorating)
                    .frame(width: size, height: size)
            }
        }
        .scaleEffect(drag == .zero ? 1 : 1.12)
        .contentShape(Circle().scale(0.8))
        .gesture(moveGesture, including: decorating ? .all : .subviews)
        .onTapGesture { if decorating { onTap() } }
        .allowsHitTesting(decorating)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.name)
        .accessibilityValue(growthDescription)
        .accessibilityHint(decorating ? "Drag to move it, or tap for options" : "")
        .accessibilityAddTraits(decorating ? .isButton : [])
        .accessibilityActions {
            if decorating {
                Button("Move up") { nudge(0, -6) }
                Button("Move down") { nudge(0, 6) }
                Button("Move left") { nudge(-6, 0) }
                Button("Move right") { nudge(6, 0) }
            }
        }
        .accessibilityIdentifier("camp-item-\(item.id)")
        .position(x: center.x + drag.width, y: center.y + drag.height)
    }

    /// "Sapling, 3 waterings to the next stage", "Willow arch".
    private var growthDescription: String {
        guard let growth else { return "" }
        // What a sighted player sees: the tree leaning towards the other.
        let reaching = lean.map { ", leaning towards the willow on the \($0 == .left ? "left" : "right")" } ?? ""
        guard let left = growth.wateringsToNextStage else { return growth.stage.name + reaching }
        return "\(growth.stage.name)\(reaching), \(left == 1 ? "1 watering" : "\(left) waterings") to the next stage"
    }

    private var moveGesture: some Gesture {
        // Measured on screen: the decoration follows the finger, so measuring in
        // its own (moving) space would come out short and drop it partway.
        DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .updating($drag) { value, state, _ in state = value.translation }
            .onEnded { value in
                let x = point.fractionX + value.translation.width / width
                let y = point.fractionY + value.translation.height / width
                onMove(CampPoint(fractionX: x, fractionY: y))
            }
    }

    private func nudge(_ dx: Int, _ dy: Int) {
        onMove(CampPoint(x: point.x + dx, y: point.y + dy))
    }
}

/// The little switch box on a strand's post: tap it for the light settings.
private struct LightSwitch: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Canvas { context, size in
                // A box with a lever: up and gold when lit, down when not.
                // A small box drawn in the middle of a comfortable tap target.
                let inset = CGRect(x: (size.width - 15) / 2, y: (size.height - 19) / 2, width: 15, height: 19)
                context.fill(Path(inset), with: .color(PixelPalette.plum))
                context.fill(Path(inset.insetBy(dx: 1.5, dy: 1.5)), with: .color(PixelPalette.parchment))
                let lever = CGRect(
                    x: inset.midX - inset.width * 0.18,
                    y: isOn ? inset.minY + inset.height * 0.18 : inset.midY,
                    width: inset.width * 0.36,
                    height: inset.height * 0.32
                )
                context.fill(Path(lever), with: .color(isOn ? PixelPalette.gold : PixelPalette.woodDark))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Light settings")
        .accessibilityValue(isOn ? "Lit" : "Off")
        .accessibilityIdentifier("string-lights-switch")
    }
}
