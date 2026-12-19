class_name BusinessSimulator
extends RefCounted
## Company ledgers layered over settlement production. Facilities do not operate for free:
## companies carry payroll, operating costs, cash, debt, and employment.

const INDUSTRY_OUTPUT := {
	"farms": "food",
	"water_works": "water",
	"power_plants": "energy",
	"refineries": "fuel",
	"mines": "ore",
	"fabricators": "components",
	"medical_labs": "medicine",
	"workshops": "luxuries"
}
const INDUSTRY_NAMES := {
	"farms": "Agricultural",
	"water_works": "Waterworks",
	"power_plants": "Energy",
	"refineries": "Refining",
	"mines": "Mining",
	"fabricators": "Manufacturing",
	"medical_labs": "Medical",
	"workshops": "Industrial"
}
const EMPLOYMENT_SHARES := {
	"farms": 0.018, "water_works": 0.005, "power_plants": 0.004,
	"refineries": 0.003, "mines": 0.012, "fabricators": 0.009,
	"medical_labs": 0.003, "workshops": 0.008
}
const COMPANY_SUFFIXES: Array[String] = [
	"Industries", "Combine", "Works", "Consortium", "Holdings",
	"Collective", "Trading Company", "Resource Group"
]


static func create_companies(seed_value: int, industries: Dictionary, population: int, economic_model: String) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var companies: Array[Dictionary] = []
	for industry_variant in INDUSTRY_OUTPUT.keys():
		var industry := str(industry_variant)
		var facilities := int(industries.get(industry, 0))
		if facilities <= 0:
			continue
		var output_good := str(INDUSTRY_OUTPUT[industry])
		var employees := maxi(2, roundi(float(population) * float(EMPLOYMENT_SHARES[industry])))
		var ownership := _ownership_for_model(economic_model, rng)
		var cash := rng.randf_range(800.0, 4500.0)
		companies.append({
			"id": "%d:company:%s" % [seed_value, industry],
			"name": "%s %s" % [INDUSTRY_NAMES[industry], COMPANY_SUFFIXES[rng.randi_range(0, COMPANY_SUFFIXES.size() - 1)]],
			"industry": industry,
			"output_good": output_good,
			"ownership": ownership,
			"facilities": facilities,
			"employees": employees,
			"wage_per_worker": rng.randf_range(1.4, 2.8),
			"cash": cash,
			"debt": rng.randf_range(0.0, 1200.0),
			"reputation": rng.randf_range(0.35, 0.85),
			"productivity": rng.randf_range(0.72, 1.18),
			"revenue": 0.0,
			"payroll": 0.0,
			"operating_cost": 0.0,
			"profit": 0.0,
			"lifetime_profit": 0.0,
			"missed_payroll_days": 0,
			"status": "operating"
		})
	return companies


static func simulate_day(companies: Array, economy: Dictionary) -> void:
	var production: Dictionary = economy.get("daily_production", {})
	var demand: Dictionary = economy.get("daily_demand", {})
	var prices: Dictionary = economy.get("prices", {})
	var total_payroll := 0.0
	var total_revenue := 0.0
	var total_profit := 0.0
	var employed := 0
	for company_variant in companies:
		if not company_variant is Dictionary:
			continue
		var company: Dictionary = company_variant
		if str(company.get("status", "operating")) == "bankrupt":
			continue
		var output_good := str(company.get("output_good", ""))
		var units_available := float(production.get(output_good, 0.0)) * float(company.get("productivity", 1.0))
		var sold_units := minf(units_available, float(demand.get(output_good, 0.0)))
		var revenue := sold_units * float(prices.get(output_good, 1.0))
		var employees := int(company.get("employees", 0))
		var wage := float(company.get("wage_per_worker", 1.0))
		var payroll := float(employees) * wage
		var overhead := float(company.get("facilities", 1)) * 1.5 + float(employees) * 0.28
		var interest := float(company.get("debt", 0.0)) * 0.0008
		var profit := revenue - payroll - overhead - interest
		var cash := maxf(0.0, float(company.get("cash", 0.0)) + profit)
		var debt := float(company.get("debt", 0.0))
		if profit < 0.0 and cash <= 0.0:
			debt += minf(-profit, 25.0)
			company["missed_payroll_days"] = int(company.get("missed_payroll_days", 0)) + 1
		else:
			company["missed_payroll_days"] = maxi(0, int(company.get("missed_payroll_days", 0)) - 1)
		if int(company["missed_payroll_days"]) >= 30:
			company["status"] = "bankrupt"
			employees = 0
			company["employees"] = 0
			profit = minf(profit, 0.0)
		else:
			if profit < 0.0 and employees > 2 and int(company["missed_payroll_days"]) > 5:
				employees = maxi(2, roundi(float(employees) * 0.995))
				company["employees"] = employees
		if profit > 0.0:
			company["reputation"] = clampf(float(company.get("reputation", 0.5)) + 0.0005, 0.05, 0.99)
			debt = maxf(0.0, debt - profit * 0.12)
		else:
			company["reputation"] = clampf(float(company.get("reputation", 0.5)) - 0.0008, 0.02, 0.99)
		company["cash"] = cash
		company["debt"] = debt
		company["revenue"] = revenue
		company["payroll"] = payroll
		company["operating_cost"] = overhead + interest
		company["profit"] = profit
		company["lifetime_profit"] = float(company.get("lifetime_profit", 0.0)) + profit
		total_payroll += payroll
		total_revenue += revenue
		total_profit += profit
		employed += employees
	economy["company_payroll"] = total_payroll
	economy["company_revenue"] = total_revenue
	economy["company_profit"] = total_profit
	economy["company_employment"] = employed


static func summary(companies: Array) -> Dictionary:
	var count := 0
	var active := 0
	var jobs := 0
	var profit := 0.0
	for company_variant in companies:
		if not company_variant is Dictionary:
			continue
		count += 1
		var company: Dictionary = company_variant
		if str(company.get("status", "operating")) == "operating":
			active += 1
		jobs += int(company.get("employees", 0))
		profit += float(company.get("profit", 0.0))
	return {"count": count, "active": active, "jobs": jobs, "daily_profit": profit}


static func _ownership_for_model(model: String, rng: RandomNumberGenerator) -> String:
	match model:
		"planned": return "state-owned"
		"cooperative": return "worker cooperative"
		"guild": return "trade guild"
		"subsistence": return "municipal enterprise"
		_:
			return "private corporation" if rng.randf() > 0.18 else "family business"
