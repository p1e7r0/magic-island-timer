import Foundation

public enum CustomDuration {
    public static let minimumSeconds = 60
    public static let maximumSeconds = 12 * 3600
    public static let defaultSeconds = 10 * 60

    private static let fineStepSeconds = 60
    private static let coarseStepSeconds = 5 * 60
    private static let coarseThresholdSeconds = 30 * 60

    public static func adjusted(_ seconds: Int, steps: Int) -> Int {
        var result = seconds
        for _ in 0..<abs(steps) {
            if steps > 0 {
                result += result >= coarseThresholdSeconds ? coarseStepSeconds : fineStepSeconds
            } else {
                result -= result > coarseThresholdSeconds ? coarseStepSeconds : fineStepSeconds
            }
        }
        return min(max(result, minimumSeconds), maximumSeconds)
    }
}
