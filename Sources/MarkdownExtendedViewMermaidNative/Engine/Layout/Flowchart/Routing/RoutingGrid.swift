// RoutingGrid.swift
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
/// The search grid of the router, with the obstacles that reach into each cell.
struct RoutingGrid: Sendable {
    /// Width and height of a cell.
    let cell: Float
    let columns: Int
    let rows: Int
    private let minX: Float
    private let minY: Float
    /// Where the obstacles of each cell begin in `obstacleIndices`, with one more
    /// entry for the end of the last cell.
    private let firstObstacle: [Int]
    private let obstacleIndices: [Int]

    private static let minCell: Float = 6

    /// A grid over all `obstacles` and `margin` around them, or `nil` without
    /// obstacles or when it would have more than `maxCells` cells.
    init?(obstacles: [Obstacle], cell: Float, margin: Float, maxCells: Int) {
        guard let bounds = Bounds(of: obstacles) else { return nil }
        let minX = bounds.minX - margin
        let minY = bounds.minY - margin
        let cell = Float.maximum(cell, Self.minCell)
        let columns = Routing.wholeNumber(((bounds.maxX + margin - minX) / cell).rounded(.up)) + 1
        let rows = Routing.wholeNumber(((bounds.maxY + margin - minY) / cell).rounded(.up)) + 1
        guard columns > 1, rows > 1, columns * rows <= maxCells else { return nil }
        self.cell = cell
        self.columns = columns
        self.rows = rows
        self.minX = minX
        self.minY = minY

        func span(_ start: Float, _ size: Float, from origin: Float, count: Int) -> Range<Int> {
            let first = Routing.wholeNumber(Float.maximum(((start - origin) / cell).rounded(.down), 0))
            let last = Routing.wholeNumber(
                Float.minimum(((start + size - origin) / cell).rounded(.down), Float(count - 1))
            )
            return first..<max(first, last + 1)
        }
        let covered = obstacles.map { obstacle in
            (columns: span(obstacle.rect.x, obstacle.rect.width, from: minX, count: columns),
             rows: span(obstacle.rect.y, obstacle.rect.height, from: minY, count: rows))
        }
        // Count the obstacles of each cell, turn the counts into positions, and fill.
        var next = [Int](repeating: 0, count: columns * rows + 1)
        for area in covered {
            for row in area.rows {
                for column in area.columns { next[row * columns + column + 1] += 1 }
            }
        }
        for index in 1..<next.count { next[index] += next[index - 1] }
        firstObstacle = next
        var indices = [Int](repeating: 0, count: next[next.count - 1])
        for (obstacle, area) in covered.enumerated() {
            for row in area.rows {
                for column in area.columns {
                    let cellIndex = row * columns + column
                    indices[next[cellIndex]] = obstacle
                    next[cellIndex] += 1
                }
            }
        }
        obstacleIndices = indices
    }

    /// Index of the cell that holds `point`, counted row by row, or `nil` outside
    /// the grid.
    func cellIndex(of point: LayoutPoint) -> Int? {
        let column = Routing.wholeNumber(((point.x - minX) / cell).rounded(.down))
        let row = Routing.wholeNumber(((point.y - minY) / cell).rounded(.down))
        guard column >= 0, row >= 0, column < columns, row < rows else { return nil }
        return row * columns + column
    }

    func cellCenter(column: Int, row: Int) -> LayoutPoint {
        LayoutPoint(x: minX + (Float(column) + 0.5) * cell, y: minY + (Float(row) + 0.5) * cell)
    }

    /// Whether `isHit` holds for one of the obstacles that reach into a cell. It is
    /// called with the obstacle's index.
    @inline(__always)
    func containsObstacle(inCell index: Int, where isHit: (Int) -> Bool) -> Bool {
        for position in firstObstacle[index]..<firstObstacle[index + 1] where isHit(obstacleIndices[position]) {
            return true
        }
        return false
    }

    /// The smallest rectangle around all obstacles.
    private struct Bounds {
        var minX = Float.greatestFiniteMagnitude
        var minY = Float.greatestFiniteMagnitude
        var maxX = -Float.greatestFiniteMagnitude
        var maxY = -Float.greatestFiniteMagnitude

        init?(of obstacles: [Obstacle]) {
            for obstacle in obstacles {
                minX = Float.minimum(minX, obstacle.rect.x)
                minY = Float.minimum(minY, obstacle.rect.y)
                maxX = Float.maximum(maxX, obstacle.rect.x + obstacle.rect.width)
                maxY = Float.maximum(maxY, obstacle.rect.y + obstacle.rect.height)
            }
            if minX == Float.greatestFiniteMagnitude { return nil }
        }
    }
}

extension Routing {
    private static let routingCellRatio: Float = 0.35
    private static let routingCellMin: Float = 8
    /// How much larger the cells of the second grid are, used when a path found on the
    /// first one is still obstructed.
    private static let routingCellFallbackScale: Float = 1.45
    private static let gridMarginMinSpacing: Float = 24
    /// Every grid may have this many cells, whatever the limit on search steps.
    private static let gridCellFloor = 3000

    /// Width of a grid cell; also the raster to which ports are aligned.
    static func routingCellSize(config: LayoutConfig) -> Float {
        let configured = config.flowchart.routing.gridCell
        let cell = configured <= 0 ? config.nodeSpacing * routingCellRatio : configured
        return Float.maximum(cell, routingCellMin)
    }

    /// The grid for the edges of a diagram, or `nil` when it would be too large.
    static func buildRoutingGrid(obstacles: [Obstacle], config: LayoutConfig) -> RoutingGrid? {
        RoutingGrid(
            obstacles: obstacles,
            cell: routingCellSize(config: config),
            margin: Float.maximum(config.nodeSpacing, gridMarginMinSpacing) * 2,
            maxCells: max(config.flowchart.routing.maxSteps / 16, gridCellFloor)
        )
    }

    /// A coarser grid than the one with cells of `baseCell`.
    static func buildFallbackRoutingGrid(
        obstacles: [Obstacle], config: LayoutConfig, baseCell: Float
    ) -> RoutingGrid? {
        let cell = Float.maximum(
            Float.maximum(baseCell * routingCellFallbackScale, baseCell + 2), routingCellMin
        )
        if cell <= baseCell + 0.5 { return nil }
        return RoutingGrid(
            obstacles: obstacles,
            cell: cell,
            margin: Float.maximum(config.nodeSpacing, gridMarginMinSpacing) * 2,
            maxCells: max(config.flowchart.routing.maxSteps / 14, gridCellFloor)
        )
    }
}
