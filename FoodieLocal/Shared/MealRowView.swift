import SwiftUI

struct MealRowView: View {
    let meal: MealEntry

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: meal.mealType.systemImage)
                .font(.title3)
                .foregroundStyle(.orange)
                .frame(width: 34, height: 34)
                .background(.orange.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(meal.name)
                    .font(.body.weight(.medium))
                    .lineLimit(2)
                Text(meal.consumedAt.foodieTime)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Text(AppLocalization.mealCalories(calories: meal.calories.foodieWholeNumber))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            AppLocalization.mealAccessibility(
                name: meal.name,
                calories: meal.calories.foodieWholeNumber,
                time: meal.consumedAt.foodieTime
            )
        )
    }
}
