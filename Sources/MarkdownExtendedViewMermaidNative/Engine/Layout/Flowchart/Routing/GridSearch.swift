// GridSearch.swift
// MarkdownExtendedView
//
// Copyright 2025 Christian C. Berclaz
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
/// An A* search over a `RoutingGrid` for the cheapest path of one edge.
///
/// A state of the search is a cell together with the direction in which it was
/// entered, because a turn costs extra. The states are numbered row by row, four to
/// a cell. Costs are whole numbers, scaled up to keep fractions of a cell.
struct GridSearch {
    private static let costScale: Float = 1000
    private static let minStepLimit = 10_000
    /// The four moves; their positions are the direction part of a state's number.
    private static let moves: [(column: Int, row: Int)] = [(0, -1), (0, 1), (-1, 0), (1, 0)]
    private static let noState: Int32 = -1

    private let grid: RoutingGrid
    private let rects: [LayoutRect]
    /// For each obstacle, whether it stands in the way of this edge.
    private let blocks: [Bool]
    private let labelZone: LayoutRect?
    private let occupancy: EdgeOccupancy?
    private let start: Int
    private let end: Int
    private let endColumn: Int
    private let endRow: Int
    private let costs: Costs
    private let stepLimit: Int

    /// The lowest cost found for each state, and the state before it on that way.
    private var bestCost: [UInt32]
    private var previous: [Int32]
    private var queue = GridQueue()

    /// Prepare a search between two different cells of `grid`.
    init(context: RouteContext, grid: RoutingGrid, occupancy: EdgeOccupancy?, start: Int, end: Int) {
        self.grid = grid
        self.occupancy = occupancy
        self.start = start
        self.end = end
        endColumn = end % grid.columns
        endRow = end / grid.columns
        rects = context.obstacles.map(\.rect)
        blocks = context.obstacles.map { $0.blocksEdge(fromId: context.fromId, toId: context.toId) }
        labelZone = context.preferredLabelZone
        let routing = context.config.flowchart.routing
        let distance = abs(endColumn - start % grid.columns) + abs(endRow - start / grid.columns)
        costs = Costs(routing: routing, cell: grid.cell, distance: distance)
        stepLimit = max(routing.maxSteps, Self.minStepLimit)
        let states = grid.columns * grid.rows * Self.moves.count
        bestCost = [UInt32](repeating: .max, count: states)
        previous = [Int32](repeating: Self.noState, count: states)
    }

    /// The cells of the cheapest path from start to end, or `nil` when there is none
    /// or the search takes too long.
    mutating func run() -> [Int]? {
        for move in Self.moves.indices {
            let state = start * Self.moves.count + move
            bestCost[state] = 0
            queue.push(GridEntry(estimate: 0, cost: 0, state: state))
        }
        var steps = 0
        while let entry = queue.pop() {
            steps += 1
            if steps > stepLimit { return nil }
            // A cheaper way to this state was found after the entry was queued.
            if entry.cost != bestCost[entry.state] { continue }
            if entry.state / Self.moves.count == end { return cells(endingAt: entry.state) }
            expand(entry)
        }
        return nil
    }

    private mutating func expand(_ entry: GridEntry) {
        let columns = grid.columns
        let cell = entry.state / Self.moves.count
        let direction = entry.state % Self.moves.count
        let column = cell % columns
        let row = cell / columns
        for (moveIndex, move) in Self.moves.enumerated() {
            let nextColumn = column + move.column
            let nextRow = row + move.row
            guard nextColumn >= 0, nextRow >= 0, nextColumn < columns, nextRow < grid.rows else { continue }
            let next = nextRow * columns + nextColumn
            let center = grid.cellCenter(column: nextColumn, row: nextRow)
            if next != end && next != start && isBlocked(next, center: center) { continue }

            var cost = entry.cost.addingSaturated(costs.step)
            if direction != moveIndex { cost = cost.addingSaturated(costs.turn) }
            if let weight = occupancy?.weight(at: center), weight > 0 {
                let compressed = UInt32(Float(weight).squareRoot().rounded())
                cost = cost.addingSaturated(compressed.multipliedSaturated(by: costs.occupancy))
            }
            let state = next * Self.moves.count + moveIndex
            if cost >= bestCost[state] { continue }
            bestCost[state] = cost
            previous[state] = Int32(truncatingIfNeeded: entry.state)
            let remaining = UInt32(abs(nextColumn - endColumn) + abs(nextRow - endRow))
            let estimate = cost.addingSaturated(remaining.multipliedSaturated(by: costs.step))
            queue.push(GridEntry(estimate: estimate, cost: cost, state: state))
        }
    }

    private func isBlocked(_ cell: Int, center: LayoutPoint) -> Bool {
        let isInObstacle = grid.containsObstacle(inCell: cell) { obstacle in
            blocks[obstacle] && Routing.contains(rects[obstacle], center)
        }
        if isInObstacle { return true }
        return labelZone.map { Routing.contains($0, center) } ?? false
    }

    /// Follow the search back from `state` and return the cells in travel order.
    private func cells(endingAt state: Int) -> [Int] {
        var cells: [Int] = []
        var current = Int32(truncatingIfNeeded: state)
        while current != Self.noState {
            cells.append(Int(current) / Self.moves.count)
            current = previous[Int(current)]
        }
        return cells.reversed()
    }

    /// What the search charges for each move. A longer way makes turns dearer and
    /// used cells cheaper.
    private struct Costs {
        let step: UInt32
        let turn: UInt32
        /// Charge per unit of weight of a used cell.
        let occupancy: UInt32

        init(routing: FlowchartRoutingConfig, cell: Float, distance: Int) {
            let turnScale: Float
            if distance <= 8 {
                turnScale = 0.85
            } else if distance >= 42 {
                turnScale = 1.35
            } else {
                turnScale = 0.85 + (Float(distance) - 8) * (0.5 / 34)
            }
            let occupancyScale: Float
            if distance <= 10 {
                occupancyScale = 0.9
            } else if distance >= 36 {
                occupancyScale = 0.6
            } else {
                occupancyScale = 0.9 - (Float(distance) - 10) * (0.3 / 26)
            }
            step = Self.whole(cell * costScale)
            turn = Self.whole(routing.turnPenalty * turnScale * cell * costScale)
            occupancy = max(Self.whole(routing.occupancyWeight * occupancyScale * cell * costScale), 1)
        }

        private static func whole(_ value: Float) -> UInt32 {
            let rounded = value.rounded()
            if rounded.isNaN || rounded <= 0 { return 0 }
            return rounded >= 0x1p32 ? .max : UInt32(rounded)
        }
    }
}

/// A state waiting to be examined.
private struct GridEntry {
    /// The estimated cost of the whole way in the upper half, the cost so far in the
    /// lower half, so that one comparison orders by both.
    private let priority: UInt64
    let state: Int

    init(estimate: UInt32, cost: UInt32, state: Int) {
        priority = UInt64(estimate) << 32 | UInt64(cost)
        self.state = state
    }

    var cost: UInt32 { UInt32(truncatingIfNeeded: priority) }

    /// Whether this entry is examined before `other`: the lower estimate first, then
    /// the lower cost, then the state further down, further right, and with the later
    /// direction.
    @inline(__always)
    func comesBefore(_ other: GridEntry) -> Bool {
        priority != other.priority ? priority < other.priority : state > other.state
    }
}

/// A binary heap that returns the entry to examine first.
private struct GridQueue {
    private var entries: [GridEntry] = []

    mutating func push(_ entry: GridEntry) {
        entries.append(entry)
        var child = entries.count - 1
        while child > 0 {
            let parent = (child - 1) / 2
            guard entry.comesBefore(entries[parent]) else { break }
            entries[child] = entries[parent]
            child = parent
        }
        entries[child] = entry
    }

    mutating func pop() -> GridEntry? {
        guard let last = entries.popLast() else { return nil }
        guard let first = entries.first else { return last }
        var parent = 0
        while true {
            var child = 2 * parent + 1
            guard child < entries.count else { break }
            if child + 1 < entries.count, entries[child + 1].comesBefore(entries[child]) { child += 1 }
            guard entries[child].comesBefore(last) else { break }
            entries[parent] = entries[child]
            parent = child
        }
        entries[parent] = last
        return first
    }
}

extension UInt32 {
    fileprivate func addingSaturated(_ other: UInt32) -> UInt32 {
        let (sum, overflow) = addingReportingOverflow(other)
        return overflow ? .max : sum
    }

    fileprivate func multipliedSaturated(by other: UInt32) -> UInt32 {
        let (product, overflow) = multipliedReportingOverflow(by: other)
        return overflow ? .max : product
    }
}

extension Routing {
    /// The cheapest path from `start` to `end` on `grid`, with right-angled turns, or
    /// `nil` when the grid router is switched off, a point lies outside the grid or
    /// no path exists.
    static func routeEdgeWithGrid(
        context: RouteContext, grid: RoutingGrid, occupancy: EdgeOccupancy?,
        from start: LayoutPoint, to end: LayoutPoint
    ) -> [LayoutPoint]? {
        guard context.config.flowchart.routing.enableGridRouter,
              let startCell = grid.cellIndex(of: start),
              let endCell = grid.cellIndex(of: end)
        else { return nil }
        if startCell == endCell { return [start, end] }
        var search = GridSearch(
            context: context, grid: grid, occupancy: occupancy, start: startCell, end: endCell
        )
        guard let cells = search.run() else { return nil }

        let centers = cells.map { grid.cellCenter(column: $0 % grid.columns, row: $0 / grid.columns) }
        guard let first = centers.first, let last = centers.last else { return nil }
        // Reach the raster of cell centres with a right angle at both ends.
        let entry = context.startSide.isVertical
            ? LayoutPoint(x: first.x, y: start.y) : LayoutPoint(x: start.x, y: first.y)
        let exit = context.endSide.isVertical
            ? LayoutPoint(x: last.x, y: end.y) : LayoutPoint(x: end.x, y: last.y)
        return compressPath([start, entry] + centers + [exit, end])
    }
}
