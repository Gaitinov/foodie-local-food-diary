import SwiftUI

struct NutritionSummaryView: View {
    let title: String
    let total: NutritionValues
    let goals: NutritionValues

    init(
        title: String = "Сегодня",
        total: NutritionValues,
        goals: NutritionValues
    ) {
        self.title = title
        self.total = total
        self.goals = goals
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.headline)
                Spacer()
                Text("\(total.calories.foodieWholeNumber) / \(goals.calories.foodieWholeNumber) ккал")
                    .font(.headline)
                    .foregroundStyle(.orange)
            }

            ProgressView(value: progress(for: total.calories, goal: goals.calories))
                .tint(.orange)
                .accessibilityLabel("Прогресс калорий")
                .accessibilityValue("\(total.calories.foodieWholeNumber) из \(goals.calories.foodieWholeNumber) килокалорий")

            HStack(spacing: 12) {
                NutrientMetric(title: "Белки", value: total.protein, goal: goals.protein, unit: "г", color: .blue)
                NutrientMetric(title: "Жиры", value: total.fat, goal: goals.fat, unit: "г", color: .yellow)
                NutrientMetric(title: "Углеводы", value: total.carbs, goal: goals.carbs, unit: "г", color: .purple)
            }
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func progress(for value: Double, goal: Double) -> Double {
        guard goal > 0 else { return 0 }
        return min(max(value / goal, 0), 1)
    }
}

private struct NutrientMetric: View {
    let title: String
    let value: Double
    let goal: Double
    let unit: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(value.foodieNumber) / \(goal.foodieNumber) \(unit)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(value.foodieNumber) из \(goal.foodieNumber) \(unit)")
    }
}

#Preview {
    NutritionSummaryView(
        total: NutritionValues(calories: 1_640, protein: 95, fat: 62, carbs: 175),
        goals: NutritionValues(calories: 2_100, protein: 140, fat: 70, carbs: 250)
    )
    .padding()
}
