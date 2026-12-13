class_name CareerState
extends RefCounted

# Career arithmetic. The rank, salary and reputation state stays in OSState;
# the formulas live here so the app, the report and the tests share one answer.

static func salary_text(salary: int) -> String:
	var digits := str(salary)
	var out := ""
	var placed := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		placed += 1
		if placed % 3 == 0 and i > 0:
			out = "," + out
	return "$" + out

static func score(technical: int, investigation: int, accuracy: int, reporting: int, communication: int, scope: int) -> int:
	var total := float(technical) * 0.25 + float(investigation) * 0.2 + float(accuracy) * 0.15 + float(reporting) * 0.2 + float(communication) * 0.1 + float(scope) * 0.1
	return int(round(total))

# The career score a rank needs before a promotion can be taken.
static func promotion_threshold(rank: int) -> int:
	return 60 if rank <= 1 else 70
