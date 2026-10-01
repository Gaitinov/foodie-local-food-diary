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
        self.title = AppLocalization.string(title)
        self.total = total
        self.goals = goals
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.headline)
                Spacer()
                Text(
                    AppLocalization.calorieProgress(
                        current: total.calories.foodieWholeNumber,
                        goal: goals.calories.foodieWholeNumber
                    )
                )
                    .font(.headline)
                    .foregroundStyle(.orange)
            }

            ProgressView(value: progress(for: total.calories, goal: goals.calories))
                .tint(.orange)
                .accessibilityLabel(AppLocalization.string("Прогресс калорий"))
                .accessibilityValue(
                    AppLocalization.calorieAccessibility(
                        current: total.calories.foodieWholeNumber,
                        goal: goals.calories.foodieWholeNumber
                    )
                )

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

struct DraftNutritionSummaryView: View {
    let total: NutritionValues

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(AppLocalization.string("Итого"))
                .font(.headline)

            HStack(spacing: 10) {
                DraftNutrientCell(title: "Калории", value: total.calories, unit: "ккал")
                DraftNutrientCell(title: "Белки", value: total.protein, unit: "г")
                DraftNutrientCell(title: "Жиры", value: total.fat, unit: "г")
                DraftNutrientCell(title: "Углеводы", value: total.carbs, unit: "г")
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct DraftNutrientCell: View {
    let title: String
    let value: Double
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(AppLocalization.string(title))
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(value.foodieNumber) \(AppLocalization.string(unit))")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
            Text(AppLocalization.string(title))
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(
                AppLocalization.nutrientProgress(
                    value: value.foodieNumber,
                    goal: goal.foodieNumber,
                    unit: unit
                )
            )
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            ProgressView(value: progress)
                .tint(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppLocalization.string(title))
        .accessibilityValue(
            AppLocalization.nutrientAccessibility(
                value: value.foodieNumber,
                goal: goal.foodieNumber,
                unit: unit
            )
        )
    }

    private var progress: Double {
        goal > 0 && value.isFinite ? min(value / goal, 1) : 0
    }
}

#Preview {
    NutritionSummaryView(
        total: NutritionValues(calories: 1_640, protein: 95, fat: 62, carbs: 175),
        goals: NutritionValues(calories: 2_100, protein: 140, fat: 70, carbs: 250)
    )
    .padding()
}
