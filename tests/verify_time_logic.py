
import sys
import os

# Add backend directory to path
sys.path.append(os.path.abspath(os.path.join(os.path.dirname(__file__), '../backend')))

from app.config import get_current_meal_type, settings

def test_meal_types():
    test_cases = [
        (6, [], "Before hours"),
        (7, ["breakfast"], "Breakfast start"),
        (7.5, ["breakfast"], "During breakfast"),
        (8, ["breakfast", "lunch"], "Overlap start"),
        (11, ["breakfast", "lunch"], "During overlap"),
        (12, ["lunch"], "Breakfast ends, Lunch continues"),
        (15, ["lunch"], "Lunch ends soon"),
        (16, ["dinner"], "Lunch ends, Dinner starts"),
        (21, ["dinner"], "During dinner"),
        (22, [], "After hours")
    ]
    
    print(f"Settings: Breakfast {settings.breakfast_start_hour}-{settings.breakfast_end_hour}, Lunch {settings.lunch_start_hour}-{settings.lunch_end_hour}, Dinner {settings.dinner_start_hour}-{settings.dinner_end_hour}")
    
    failed = False
    for hour, expected, description in test_cases:
        actual = get_current_meal_type(hour)
        # Sort lists for comparison
        actual.sort()
        expected.sort()
        
        if actual != expected:
            print(f"❌ FAIL: {description} (Hour {hour}): Expected {expected}, got {actual}")
            failed = True
        else:
            print(f"✅ PASS: {description} (Hour {hour}): Got {actual}")
            
    if failed:
        sys.exit(1)
    else:
        print("\nAll time logic tests passed!")

if __name__ == "__main__":
    test_meal_types()
