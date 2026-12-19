class_name HouseholdSimulator
extends RefCounted
## Aggregated household cohorts model disposable income, basic needs and financial security.

static func create_households(seed_value: int, population: int, companies: Array) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cohort_count := 12
	var cohorts: Array[Dictionary] = []
	var company_summary := BusinessSimulator.summary(companies)
	var employment_rate := clampf(float(company_summary.jobs) / maxf(1.0, float(population)), 0.08, 0.96)
	var remaining_population := population
	for index in range(cohort_count):
		var size := int(float(population) / float(cohort_count))
		if index == cohort_count - 1:
			size = remaining_population
		remaining_population -= size
		cohorts.append({
			"id": index,
			"label": ["Low-income", "Industrial", "Agricultural", "Trade", "Professional", "Public-sector", "Frontier", "Technical", "Service", "Wealthy", "Retired", "Mixed"][index],
			"population": maxi(0, size),
			"employment_rate": clampf(employment_rate + rng.randf_range(-0.22, 0.2), 0.02, 0.99),
			"average_savings": rng.randf_range(35.0, 850.0),
			"daily_income_per_person": rng.randf_range(0.7, 3.2),
			"food_security": rng.randf_range(0.62, 0.98),
			"water_security": rng.randf_range(0.7, 0.99),
			"housing_quality": rng.randf_range(0.35, 0.95),
			"health": rng.randf_range(0.55, 0.96),
			"financial_stress": rng.randf_range(0.05, 0.42)
		})
	return cohorts


static func simulate_day(households: Array, economy: Dictionary, companies: Array) -> void:
	var prices: Dictionary = economy.get("prices", {})
	var shortages: Dictionary = economy.get("shortages", {})
	var company_summary := BusinessSimulator.summary(companies)
	var employment_rate := clampf(float(company_summary.jobs) / maxf(1.0, _population(households)), 0.0, 1.0)
	var food_price := float(prices.get("food", 2.0))
	var water_price := float(prices.get("water", 1.2))
	var food_shortage := float(shortages.get("food", 0.0))
	var water_shortage := float(shortages.get("water", 0.0))
	for cohort_variant in households:
		if not cohort_variant is Dictionary:
			continue
		var cohort: Dictionary = cohort_variant
		var cohort_employment := clampf(employment_rate + (float(cohort.get("employment_rate", 0.5)) - 0.5) * 0.7, 0.0, 1.0)
		var income := float(cohort.get("daily_income_per_person", 1.0)) * cohort_employment
		var essentials_cost := food_price * 0.055 + water_price * 0.09
		var affordability := clampf(income / maxf(0.1, essentials_cost), 0.0, 1.7)
		var food_security := float(cohort.get("food_security", 0.8))
		var water_security := float(cohort.get("water_security", 0.8))
		food_security = clampf(food_security + (affordability - 0.72) * 0.012 - food_shortage * 0.035, 0.0, 1.0)
		water_security = clampf(water_security + (affordability - 0.65) * 0.009 - water_shortage * 0.04, 0.0, 1.0)
		var financial_stress := float(cohort.get("financial_stress", 0.2))
		financial_stress = clampf(financial_stress + maxf(0.0, essentials_cost - income) * 0.008 - maxf(0.0, income - essentials_cost) * 0.003, 0.0, 1.0)
		var savings := float(cohort.get("average_savings", 0.0))
		savings = maxf(0.0, savings + income - essentials_cost * 0.8)
		cohort["employment_rate"] = cohort_employment
		cohort["food_security"] = food_security
		cohort["water_security"] = water_security
		cohort["financial_stress"] = financial_stress
		cohort["average_savings"] = savings
		cohort["health"] = clampf(float(cohort.get("health", 0.75)) + (food_security + water_security - 1.4) * 0.002, 0.05, 0.99)


static func wellbeing(households: Array) -> float:
	if households.is_empty():
		return 0.65
	var weighted := 0.0
	var people := 0.0
	for cohort_variant in households:
		if not cohort_variant is Dictionary:
			continue
		var cohort: Dictionary = cohort_variant
		var size := float(cohort.get("population", 0))
		var quality := (
			float(cohort.get("food_security", 0.8)) +
			float(cohort.get("water_security", 0.8)) +
			float(cohort.get("health", 0.75)) +
			float(cohort.get("housing_quality", 0.6)) +
			(1.0 - float(cohort.get("financial_stress", 0.2)))
		) / 5.0
		weighted += quality * size
		people += size
	return weighted / people if people > 0.0 else 0.65


static func summary(households: Array) -> Dictionary:
	var total_people := 0
	var weighted_stress := 0.0
	var weighted_food := 0.0
	for cohort_variant in households:
		if not cohort_variant is Dictionary:
			continue
		var cohort: Dictionary = cohort_variant
		var size := int(cohort.get("population", 0))
		total_people += size
		weighted_stress += float(cohort.get("financial_stress", 0.0)) * float(size)
		weighted_food += float(cohort.get("food_security", 0.0)) * float(size)
	return {
		"population": total_people,
		"financial_stress": weighted_stress / maxf(1.0, float(total_people)),
		"food_security": weighted_food / maxf(1.0, float(total_people)),
		"wellbeing": wellbeing(households)
	}


static func _population(households: Array) -> float:
	var total := 0.0
	for cohort_variant in households:
		if cohort_variant is Dictionary:
			total += float(cohort_variant.get("population", 0))
	return total
