"""English wording of the exercise steps, on top of free-exercise-db.

`build_exercise_seed.py` takes each curated exercise's steps from
free-exercise-db and passes them through `edit_steps`, in this order:

1. `OWN_STEPS`: exercises upstream has no steps for, written for this app.
2. `RULES`: the same correction made everywhere (typos, "This will be your
   starting position." after a step that just described it, and the rule
   that the knees must not pass the toes, which the owner softened on
   2026-11-30).
3. `STEPS`: single steps replaced whole. Most are closers: upstream ends
   about 170 exercises with "Repeat for the recommended amount of
   repetitions.", and each now carries the cue its Arabic step already had.
4. `EDITS` and `ADDED`: corrections inside a step, and sentences added to
   the end of one (2026-12-17).

Step counts never change. `exercise_instructions_ar_*.dart` has to match
them, or the app falls back to English for the whole exercise.
"""

from __future__ import annotations

import re

KNEES = (
    "Point your knees the same way as your toes. It is fine if they travel "
    "slightly past your toes, as long as your heels stay down and nothing hurts."
)

RULES: list[tuple[re.Pattern[str], str]] = [
    (re.compile(pattern), replacement)
    for pattern, replacement in [
        (r"\bthe amount of calories\b", "the number of calories"),
        (r"\bAfter a second pause\b", "After a one-second pause"),
        (r"as you perform this (?:portion|part) of the (?:movement|motion)", "during this part"),
        # The step itself is the starting position; saying so adds nothing.
        (
            r"\s*\bThis (?:will be|is) (?:your|the) starting position"
            r"(?: of the exercise)?(?:\.|$)",
            "",
        ),
        # Knees and toes, wherever upstream uses its stock paragraph.
        (
            r"Tip: If you performed the exercise correctly, the front of the "
            r"knees? should make an imaginary straight line.*?"
            r"performed incorrectly\.",
            KNEES,
        ),
        # Points at a section free-exercise-db does not have either.
        (
            r"\(?Note: For the purposes of this discussion we will use the "
            r"medium stance.*?section\)?\.",
            "This medium stance works the legs as a whole; you can also stand "
            "narrower or wider.",
        ),
        (
            r" \(or using any of the two other positions described at the "
            r"beginning of the chapter\)",
            "",
        ),
        (r" \(my preference\)", ""),
        (r" as (?:described at|per) the beginning of (?:the|this) chapter", ""),
        # Typos and grammar.
        (r"\bas your breathe\b", "as you breathe"),
        (r"\bto starting position\b", "to the starting position"),
        (r"\buntil you (arms?)\b", r"until your \1"),
        (r"\bYou feet\b", "Your feet"),
        (r"\barms'? length\b", "arm's length"),
        (r"\bon front of\b", "in front of"),
        (r"\bin top of you\b", "above you"),
        (r"\bdumbbell on each hand\b", "dumbbell in each hand"),
        (r"\barms usually lay\b", "arms usually rest"),
        (r"\bback of the wrists lay\b", "backs of your wrists rest"),
        (r"\bare laying down\b", "are lying down"),
        (r"\bmaintaining the (torso|upper arms?) stationary\b", r"keeping your \1 still"),
        (r"\bLay\b", "Lie"),
        (r"\blay\b", "lie"),
        (r"\bThe palms of (?:the|your) hands?\b", "Your palms"),
        (r"\bthe palms of (?:the|your) hands?\b", "your palms"),
        (r"\byour palms always faces\b", "your palms always facing"),
        (r"\bshould width apart\b", "shoulder width apart"),
        (r'the letter "T: ', 'the letter "T". '),
        (r"\s*\bli>\s*$", ""),
        (r"(?<=[.]) \d$", ""),
        (r"\s+([.,])", r"\1"),
        (r"\.{2,}", "."),
        (r"([a-z])$", r"\1."),
    ]
]

OWN_STEPS: dict[str, list[str]] = {
    "push-press": [
        "Set the bar on a rack at upper-chest height. Grip it slightly wider "
        "than your shoulders and rest it on the front of your shoulders, with "
        "your elbows just in front of the bar.",
        "Step back and stand with your feet between hip and shoulder width. "
        "Take a breath and brace your stomach.",
        "Dip a few inches by bending your knees, with your torso upright and "
        "your heels on the floor.",
        "Straighten your legs hard straight away and use that drive to press "
        "the bar overhead until your arms are straight. Breathe out as you press.",
        "Lower the bar to your shoulders under control, bending your knees a "
        "little to absorb it, and steady yourself before the next rep.",
    ],
    "side-plank": [
        "Lie on your side with your legs straight, one foot on top of the "
        "other. Put your forearm on the floor with the elbow under your shoulder.",
        "Brace your stomach and glutes and lift your hips until your body "
        "makes a straight line from head to feet.",
        "Hold and keep breathing. Don't let your hips drop or roll forward. If "
        "it is too hard, bend your knees and rest on the lower one.",
        "Lower your hips slowly, then switch sides and hold for the same time.",
    ],
    "one-arm-kettlebell-swings": [
        "Put the kettlebell on the floor about a foot in front of you. Stand "
        "with your feet slightly wider than your shoulders.",
        "Push your hips back with your back flat and your knees slightly bent, "
        "and take the handle in one hand.",
        "Pull the kettlebell back between your legs, with your forearm close "
        "to your inner thigh.",
        "Drive your hips forward hard and stand tall, so that the kettlebell "
        "swings up to about chest height. Your arm only guides it. Breathe out.",
        "Let the kettlebell fall back between your legs, pushing your hips "
        "back to take its weight, and go straight into the next rep.",
        "Finish your reps and set the kettlebell down in front of you with a "
        "flat back, then switch hands.",
    ],
}

STEPS: dict[str, dict[int, str]] = {
    # Chest
    "barbell-bench-press": {4: "Keep your feet flat on the floor and your glutes on the bench for the whole set."},
    "incline-barbell-bench-press": {4: "Keep your shoulders and glutes on the bench, and don't lift your hips to help the press."},
    "decline-barbell-bench-press": {5: "Keep your legs locked in so you don't slide on the bench."},
    "dumbbell-bench-press": {5: "Don't let the dumbbells knock together at the top. Bring them close over your chest and keep the tension on."},
    "incline-dumbbell-press": {6: "Keep your back against the bench, and don't arch it more to press a heavier weight."},
    "decline-dumbbell-bench-press": {6: "Pick a weight you can control on the way down. If the dumbbells drop quickly, go lighter."},
    "dumbbell-flyes": {5: "Hold for a second with the dumbbells over your chest and your chest tight, then lower again."},
    "incline-dumbbell-flyes": {6: "Don't lower your arms further than your shoulders can take. A stretch across the chest is enough."},
    "cable-fly": {5: "Hold for a second with your hands together in front of you before you open again."},
    "cable-incline-fly": {6: "Keep your back against the bench, and don't lift your shoulders off it as you bring your hands together."},
    "cable-lying-fly": {7: "If you have to bend your elbows more to bring your hands together, the weight is too heavy."},
    "pec-deck-fly": {5: "Keep your back on the pad, and don't push your shoulders forward as you bring the handles together."},
    "chest-press-machine": {6: "Don't let the weight stack touch down between reps. Keep the tension on your chest."},
    "smith-machine-bench-press": {4: "The bar moves on a fixed path, so place the bench where it comes down on the middle of your chest."},
    "dip": {4: "Stop at a light stretch, and don't bounce out of the bottom."},
    "straight-arm-dumbbell-pullover": {6: "Hold the weight over your chest for a second before the next rep."},
    "decline-dumbbell-flyes": {5: "Hold for a second at the top before the next rep, and don't let the dumbbells knock together."},
    "incline-push-up": {3: "Push up until your arms are straight, then repeat, with your body in one line from head to heels."},
    "push-up-wide": {4: "Pause at the top. If your hips start to sag late in the set, end the set there."},
    "single-arm-cable-crossover": {5: "Hold for a second, then do the same with the other arm, and keep alternating."},
    "wide-grip-barbell-bench-press": {4: "Keep your shoulder blades pulled together on the bench, and don't bounce the bar off your chest."},
    "smith-machine-decline-press": {5: "After your last rep, rotate the bar to lock it back in place before you let go."},
    "one-arm-dumbbell-bench-press": {
        1: "Sit on a flat bench with a dumbbell in one hand resting on your thigh.",
        2: "Lie back, using your thigh to help bring the dumbbell up in front of your shoulder. Use your other hand to help place it.",
        3: "Rotate your wrist so your palm faces away from you.",
        6: "Finish your reps with this arm, keeping your hips on the bench so your body doesn't tip toward the dumbbell.",
        7: "Switch arms and do the same number of reps.",
    },
    "feet-elevated-push-up": {5: "Pause for a second at the top before the next rep, and keep your body straight from head to heels without letting your hips sag."},
    "barbell-guillotine-bench-press": {4: "The bar passes over your neck here, so use less weight than your normal bench press and don't do it without a spotter."},
    # Back
    "deadlift": {5: "Keep the bar close to your legs for the whole lift. The further it drifts from you, the more load goes to your lower back."},
    "barbell-row": {4: "If you have to raise your torso or throw the bar to finish the rep, use less weight."},
    "reverse-grip-bent-over-rows": {5: "Keep your lower back flat to the last rep. If it starts to round, end the set."},
    "dumbbell-row": {
        6: "Finish your reps with this arm without twisting your torso toward the dumbbell.",
        7: "Switch sides and do the same number of reps with the other arm.",
    },
    "bent-over-two-dumbbell-row": {4: "Keep the same torso angle from the first rep to the last, and don't drift upright as you tire."},
    "t-bar-row": {6: "Use the full range: straighten your arms at the bottom and squeeze your back at the top."},
    "seated-cable-row": {5: "Don't rock back and forth. Your torso stays upright from the start of the set to the end."},
    "smith-machine-bent-over-row": {6: "After your last rep, lock the bar into the rack before you stand up."},
    "inverted-row": {5: "Keep your body as straight as a plank, and don't let your hips drop."},
    "lat-pulldown": {6: "Don't lean back further than the angle you started at to pull the bar down."},
    "close-grip-front-lat-pulldown": {
        2: "Grab the bar with your palms facing forward and your hands closer than shoulder width.",
        6: "Pull the bar only as far as your upper chest, not down to your stomach.",
    },
    "underhand-cable-pulldowns": {6: "Start each rep with your arms straight, and don't cut the range short at the top."},
    "v-bar-pulldown": {6: "Use a weight you can hold for a second at the bottom. If you can't, go lighter."},
    "pull-up": {5: "Don't kick or swing to reach the bar. Stop when you can't do another clean rep. If you can't do one yet, use the Band Assisted Pull-Up or the Lat Pulldown."},
    "chin-up": {5: "If you can't reach the bar, use a resistance band or an assisted pull-up machine."},
    "straight-arm-pulldown": {5: "Don't bend your elbows to pull the weight. If you need to, go lighter."},
    "back-extension": {6: "If you can't come up without swinging, put the plate down and use only your body weight."},
    "elevated-cable-rows": {7: "Don't swing your torso back to pull. If you need to, use less weight."},
    "inverted-row-with-straps": {4: "Keep your hips up in line with your body. If that is hard, bend your knees and bring your feet back toward you, so you are more upright."},
    "incline-bench-pull": {
        1: "Lie face down on an incline bench set to about 30 degrees, with a barbell on the floor under it.",
        2: "Let your arms hang straight toward the floor.",
        3: "Take the bar with an overhand grip, about shoulder width or a little wider.",
        7: "If you have to lift your chest off the bench to finish the rep, use less weight.",
    },
    "seated-one-arm-cable-row": {6: "Finish your reps with your left hand, then do the same number with your right."},
    "superman": {4: "Look at the floor with your neck in line with your back, and don't throw your head up."},
    "reverse-hyperextension": {5: "Move the weight with your glutes and hamstrings, and don't let it swing on momentum."},
    "two-arm-long-bar-row": {6: "Don't raise your torso to help the pull. If you need to, use less weight."},
    "bent-arm-barbell-pullover": {5: "Don't go further behind your head than your shoulders can take without pain."},
    # Shoulders
    "overhead-press": {
        2: "Bend your knees slightly and rest the bar on the front of your shoulders. Lift it off the rack, take a step back and stand with your feet shoulder width apart.",
        3: "Press the bar over your head until your arms are straight, and hold it above your shoulders, slightly in front of your head.",
        6: "Keep your stomach and glutes tight for the whole set, and don't lean back to press the bar.",
    },
    "dumbbell-overhead-press": {6: "Keep your back against the pad and your stomach tight, and don't arch your lower back to press the weight."},
    "seated-dumbbell-press": {6: "Lower the dumbbells to shoulder level on every rep to get the full range."},
    "arnold-press": {5: "Make the turn and the press one smooth movement, without stopping halfway."},
    "machine-shoulder-military-press": {5: "Keep your back on the pad for the whole set, and don't let the weights bang between reps."},
    "handstand-push-ups": {
        1: "Stand with your back to the wall, bend down and put both hands on the floor at shoulder width.",
        2: "Walk your feet up the wall and your hands toward it until your body is as close to vertical as you can control, with your arms straight and your chest facing the wall. Keep your head in line with your body. If it is your first time, have a spotter help you.",
        5: "If you lose control on the way down, end the set. Don't chase reps at the risk of your head and neck.",
    },
    "lateral-raise": {4: "If you have to swing your body to lift, the weight is too heavy."},
    "seated-side-lateral-raise": {4: "Don't shrug your shoulders toward your ears as you lift. Let the sides of your shoulders do the work."},
    "cable-lateral-raise": {
        1: "You do this version seated and bent forward, with the cables crossed. Stand midway between two low pulleys and place a flat bench behind you, with its narrow end toward you. Select the weight on each pulley.",
        7: "Throughout the exercise, keep your upper arms perpendicular to your torso and your elbows bent at the same angle, between 10 and 30 degrees.",
    },
    "front-dumbbell-raise": {4: "Keep alternating until you have done the same number of reps with each arm."},
    "rear-delt-fly-bent-over-dumbbell": {6: "Use a light weight you can control. If you lift your chest off the bench to finish the rep, it is too heavy."},
    "upright-row": {4: "Don't lift the bar above your chin. If your shoulder hurts, end the set and use less weight."},
    "dumbbell-one-arm-shoulder-press": {6: "Finish your reps, then switch arms and do the same number."},
    "lateral-raise-with-bands": {4: "If you have to sway your torso to lift, stand so the band has less tension."},
    "front-cable-raise": {5: "Finish your reps with this arm, then switch to the right."},
    "cable-internal-rotation": {5: "Finish your reps, then switch sides and do the same number with the other arm."},
    "cuban-press": {
        2: "Keeping your upper arms where they are, rotate your shoulders outward so your forearms swing up in a half circle, until your wrists are directly above your elbows.",
        5: "Use a light weight, because the rotation loads small muscles in the shoulder.",
    },
    "seated-barbell-overhead-press": {5: "Keep your back against the pad, and don't arch your lower back to press the bar."},
    "plate-front-raise": {4: "If your torso leans back to get the plate up, choose a lighter plate."},
    "cable-rear-delt-row": {6: "Don't lean back to finish the pull. Keep your torso still and let your shoulders and arms work."},
    "lying-rear-delt-raise": {5: "If your torso lifts off the bench to finish the rep, use less weight."},
    "shoulder-external-rotation": {6: "Finish your reps, then lie on your other side and switch arms. Keep your upper arm against your side for the whole set."},
    "barbell-rear-delt-row": {5: "Hold the same torso angle for the whole set. If you rise with every pull, the weight is too heavy."},
    "behind-the-neck-press": {6: "If you feel pressure at the front of your shoulder, press from in front of your head instead."},
    "barbell-front-raise": {5: "Keep your torso still, and don't lean back to help the lift."},
    # Biceps
    "barbell-curl": {5: "Don't swing your torso or push with your hips to lift the bar."},
    "ez-bar-curl": {5: "Lower the bar until your arms are straight on every rep, and don't cut the movement short."},
    "dumbbell-curl": {4: "Don't let your elbows drift forward as you lift. Keep them by your sides."},
    "incline-dumbbell-curl": {4: "Keep your back and head on the bench for the whole set, and don't roll your shoulders forward to help."},
    "hammer-curl": {5: "Don't turn your wrists as you lift. Your palms face your torso from start to finish."},
    "cable-hammer-curls-rope-attachment": {6: "Don't let the weight pull your arms down quickly. Control it all the way."},
    "concentration-curl": {5: "Finish your reps with the right arm, then switch to the left."},
    "preacher-curl": {5: "Control the way down, and don't let the bar drop to the bottom."},
    "standing-biceps-cable-curl": {4: "Don't lean back as you lift. Your torso stays still and your elbows stay in place."},
    "reverse-curl": {4: "Keep your wrists in line with your forearms, and don't let the weight bend them back."},
    "zottman-curl": {8: "Lowering with an overhand grip is harder than lifting, so use a weight you can control on the way down."},
    "spider-curl": {7: "Keep your upper arms against the pad the whole time, so your elbows don't rise off it as you lift."},
    "alternate-hammer-curl": {6: "Keep alternating, and don't move your shoulders or sway your torso to lift."},
    "cross-body-hammer-curl": {4: "Keep alternating until you have done the same number of reps with each arm."},
    "drag-curl": {4: "If the bar moves away from your body or your elbows come forward, use less weight."},
    "high-cable-curls": {4: "Keep your upper arms at shoulder level for the whole set. If they drop, the weight is too heavy."},
    "cable-preacher-curl": {7: "Don't lift your elbows off the pad to help the curl."},
    "preacher-hammer-dumbbell-curl": {4: "Squeeze the biceps hard for a second at the top, then lower for the next rep."},
    "seated-dumbbell-curl": {5: "Sit upright with your back still. If you need to lean back, use less weight."},
    "standing-concentration-curl": {4: "Finish your reps, then switch arms and do the same number."},
    "two-arm-dumbbell-preacher-curl": {4: "Squeeze the biceps hard for a second at the top. Don't let your arms drop at the bottom; lower under control through the full range."},
    "close-grip-standing-barbell-curl": {5: "If your elbows drift forward at the top, bring them back to your sides before the next rep."},
    "standing-reverse-dumbbell-curl": {4: "Keep your wrists straight in line with your forearms, and don't let them bend down."},
    "alternating-standing-dumbbell-curl": {5: "Keep alternating, and don't start one hand until the other is all the way down."},
    "close-grip-ez-bar-curl": {5: "If you have to swing your body to lift the bar, use less weight."},
    "wide-grip-barbell-curl": {5: "Keep your elbows against your body from the first rep to the last."},
    "reverse-barbell-preacher-curl": {5: "The overhand grip is weaker, so start lighter than your normal curl."},
    # Triceps
    "tricep-pushdown": {5: "Don't lean over the rope to push it with your body weight. Let your triceps do the work."},
    "triceps-pushdown-v-bar-attachment": {5: "On the way up, don't let your elbows move forward or away from your sides."},
    "close-grip-bench-press": {4: "Keep your wrists straight above your elbows and your feet flat on the floor for the whole set."},
    "skull-crusher": {4: "The bar comes down toward your forehead, so start light and use a spotter when you add weight."},
    "overhead-tricep-extension": {5: "Don't let your elbows flare out. Keep them close to your head."},
    "seated-triceps-press": {4: "If your elbows spread to the sides, use less weight."},
    "tricep-dumbbell-kickback": {4: "Don't swing the dumbbell or move your shoulder to lift it. If you need to, the weight is too heavy."},
    "tricep-dip": {4: "Lower and press under control, without bouncing out of the bottom."},
    "bench-dips": {4: "Keep your back close to the edge of the bench on the way down and up."},
    "cable-incline-triceps-extension": {5: "If your elbows start to flare out, the weight is too heavy."},
    "cable-one-arm-tricep-extension": {6: "Finish your reps, then switch arms and do the same number."},
    "dip-machine": {5: "Don't shrug your shoulders toward your ears as you press. Keep them down."},
    "jm-press": {5: "Keep your elbows close to your body for the whole set, and don't let them flare out."},
    "lying-dumbbell-tricep-extension": {4: "Use a weight you can control near your head. If you have to move your upper arms to lift it, go lighter."},
    "reverse-grip-triceps-pushdown": {5: "Start lighter than you would with an overhand grip, and keep your wrists straight."},
    "tate-press": {5: "If you can't lower the weight this slowly, it is too heavy."},
    "parallel-bar-dip": {4: "If the front of your shoulder hurts at the bottom, don't go as deep."},
    "weighted-bench-dip": {5: "Keep your back close to the bench as you lower, and don't let it drift away."},
    "standing-overhead-barbell-triceps-extension": {5: "If your elbows flare out, the weight is too heavy."},
    "kneeling-cable-triceps-extension": {7: "Keep your upper arms on the bench. If they move to finish the rep, use less weight."},
    "lying-barbell-triceps-extension-behind-the-head": {5: "The bar passes close to your head, so always lower it slowly."},
    "incline-barbell-triceps-extension": {6: "If your elbows start to flare out, the weight is too heavy."},
    "decline-ez-bar-triceps-extension": {5: "Start light until you are used to the bar passing near your forehead."},
    # Quads and lunges
    "back-squat": {6: "After your last rep, put the bar back on the rack and check that it is settled before you step out from under it."},
    "front-squat": {6: "Keep your elbows up as you rise. If they drop, the bar slides off your shoulders."},
    "overhead-squat": {6: "Start light until you can hold the bar steady overhead."},
    "zercher-squats": {6: "Keep the bar against your body and your back straight. The load in front pulls you forward."},
    "hack-squat": {7: "After your last rep, put the safety handles back in place before you get out of the machine."},
    "smith-machine-squat": {6: "At the end of the set, rotate the bar until it catches on the hooks before you let go."},
    "one-leg-barbell-squat": {
        2: "Step under the bar, rest it on your upper back behind your shoulders, below the neck, and hold it with an overhand grip wider than your shoulders.",
        6: "If balance is hard, start with less weight until you are steady.",
        7: "Finish your reps, then switch legs.",
    },
    "leg-press": {5: "After your last rep, lock the safety handles fully. You don't want the loaded platform to fall on you."},
    "leg-extension": {4: "Don't lift your hips off the seat to straighten your legs. If you need to, use less weight."},
    "lunge": {
        3: "Step away from the rack, step forward with your right leg and lower through your hips, with your torso upright and balanced. Inhale as you go down. Take a step long enough to keep your front heel on the floor.",
        5: "Finish your reps with the right leg, then switch to the left.",
    },
    "dumbbell-lunges": {
        2: "Step forward with your right leg, about 2 feet from the foot that stays behind, and lower your body with your torso upright and balanced. Inhale as you go down. Point your front knee the same way as your toes, and take a step long enough to keep your front heel on the floor.",
        4: "Finish your reps with the right leg, then do the same number with the left.",
    },
    "dumbbell-rear-lunge": {2: "Step backward with your right leg, about 2 feet behind the left foot, and lower your body with your torso upright and balanced. Inhale as you go down. Point your front knee the same way as your toes, and keep your front heel on the floor. Flexible hip flexors make it easier to stay upright. A long step works the glutes more; a short one works the quads more."},
    "jefferson-squat": {6: "Squat down by bending your knees, with your back straight, until your upper thighs are parallel to the floor. Keep your back as vertical as possible and your head up, and point your knees the same way as your toes. Inhale as you go down."},
    "bulgarian-split-squat": {
        6: "Most of the load is on your front leg. Your back foot is only there for balance.",
        7: "Switch legs and do the same number of reps.",
    },
    "step-up": {4: "Finish all your reps with the right leg before you move to the left."},
    "barbell-full-squat": {6: "Keep your heels on the floor and your knees in line with your toes, all the way down and up."},
    "dumbbell-squat": {5: "Let the dumbbells hang at your sides with your arms relaxed, and don't let them swing."},
    "plie-dumbbell-squat": {5: "Point your knees the same way as your toes as you lower, and don't let them cave in."},
    "narrow-stance-leg-press": {5: "When you finish the set, put the safety handles back and check that they are locked, so the loaded platform can't fall on you."},
    "wide-stance-barbell-squat": {6: "In a wide stance the knees tend to cave in, so push them out in line with your toes the whole time."},
    "barbell-step-ups": {4: "Finish your reps with the right leg, then do the same number with the left."},
    "single-leg-leg-extension": {4: "Finish your reps with the first leg, then switch and do the same number."},
    "narrow-stance-squat": {
        3: "Step away from the rack and stand with your feet closer than shoulder width, around 3-6 inches apart, with the toes slightly pointed out. Keep your head up, because looking down puts you off balance, and keep your back straight.",
        6: "Having your feet close together makes balance harder, so start light until the movement is steady.",
    },
    "sissy-squat": {4: "Use a shorter range at first if you feel pressure in your knees, and go deeper over time."},
    "chair-squat": {6: "Lower at the same speed on every rep, and don't drop to the bottom to bounce out of it."},
    "barbell-hack-squat": {
        1: "Stand with a barbell on a low rack, or on the floor, just behind your heels, and your feet at shoulder width. Squat down, take the bar behind you with a shoulder width grip and your palms facing back, and stand up with it. Lifting straps can help your grip.",
        4: "Keep the bar against your legs the whole time. If it drifts away, it pulls you backward.",
    },
    "barbell-side-split-squat": {4: "Finish your reps, then switch sides."},
    # Hamstrings and glutes
    "leg-curl": {4: "Bring your legs back to the start under control as you inhale, then go on to the next rep."},
    "seated-leg-curl": {5: "Don't pull with your back or sway to move the lever. The whole movement comes from the knee."},
    "romanian-deadlift": {5: "Keep the bar against your thighs and shins on the way down and up."},
    "dumbbell-romanian-deadlift": {5: "Stop at the first strong stretch in your hamstrings, and don't round your back to go lower."},
    "stiff-legged-barbell-deadlift": {5: "Keep the bar close to your legs. If it drifts away, more of the load goes to your lower back."},
    "standing-leg-curl": {4: "Bring your leg back to the start under control as you inhale, and finish your reps with it."},
    "one-legged-cable-kickback": {
        5: "Keep your torso still, and don't arch your lower back to lift your leg higher.",
        6: "Switch legs and do the other side.",
    },
    "glute-kickback": {
        3: "Lower your leg to the start as you inhale, then lift the left leg the same way.",
        4: "Keep alternating legs until you finish your reps.",
    },
    "thigh-adductor": {4: "Choose a comfortable range on the way back, and don't let the weight pull your legs past it."},
    "thigh-abductor": {4: "If your torso leans forward to push the weight, use less."},
    # Core
    "crunches": {6: "If your neck feels strained, you are pulling your head with your hands. Relax them and let your abs lift you."},
    "sit-up": {
        2: "Place your fingertips lightly at the sides of your head. Don't pull on your neck.",
        5: "Lower under control instead of dropping to the floor, then start the next rep.",
    },
    "decline-crunch": {6: "The steeper the bench, the harder the exercise. Start with a slight angle and raise it once the movement feels solid."},
    "reverse-crunch": {
        2: "Bend your knees and lift your legs until your thighs are vertical and your shins are parallel to the floor.",
        5: "Lift your hips with your abs, and lower your legs slowly without swinging.",
    },
    "cable-crunch": {
        3: "Let the weight lift your torso until your back is straight, without arching your lower back.",
        6: "Don't sit back on your heels to pull the weight. Your hips stay still and your abs curl your torso.",
    },
    "hanging-leg-raise": {4: "If you start to swing, pause at the bottom until you are still before the next rep."},
    "russian-twist": {5: "Turn your shoulders and arms together, and do the same number of reps on each side."},
    "standing-cable-wood-chop": {7: "Keep going until you can't do another rep with good form."},
    "3-4-sit-up": {5: "Don't pull your head with your hands. Lift your torso with your abs and keep your neck relaxed."},
    "ab-crunch-machine": {4: "If you catch yourself pulling with your arms or pushing with your legs, use less weight."},
    "air-bike": {6: "Keep alternating until you have done the same number of reps on each side."},
    "alternate-heel-touchers": {5: "Keep alternating until you finish your reps, bending at the waist without straining your neck."},
    "cross-body-crunch": {5: "Keep alternating sides until you finish your reps, without pulling your head with your hands."},
    "exercise-ball-crunch": {5: "If the ball moves under you, set your feet wider for more stability."},
    "hanging-pike": {5: "If you start to swing, pause in the hang until you are still before the next rep."},
    "jackknife-sit-up": {4: "Lift your torso and legs with your abs, without throwing your arms forward for momentum."},
    "pallof-press-with-rotation": {8: "Keep going until you can't do another clean rep."},
    "stomach-vacuum": {5: "If you feel dizzy, stop and breathe normally before the next set."},
    "barbell-ab-rollout": {4: "If your lower back starts to sag, stop and shorten the range."},
    "cable-reverse-crunch": {6: "Keep going to failure, and end the set when you start swinging your legs instead of lifting your hips."},
    "toe-touch": {6: "Lift your torso with your abs, and don't throw your head forward to reach your feet."},
    "standing-cable-lift": {7: "Keep going to failure. Let your hips and back foot drive the turn so your lower back doesn't twist on its own."},
    "weighted-plate-twist": {5: "Turn your torso with the plate close to your body, and keep your feet up for the whole set."},
    "barbell-side-bend": {4: "Do the same number of reps on each side, slowly and without jerking."},
    # Calves
    "calf-raise": {5: "Don't bounce out of the bottom. Pause in the stretch, then rise."},
    "seated-calf-raise": {6: "When you finish the set, put the safety bar back before you take your legs out from under the pad."},
    "standing-calf-raise-barbell": {6: "When you finish the set, walk forward until the bar touches the rack, then set it down."},
    "calf-press-on-the-leg-press-machine": {5: "Watch your feet. If they start to slip off the edge of the platform, end the set and lock the safety handles before you adjust them."},
    "donkey-calf-raises": {5: "Keep your back straight under the pad, and let only your ankles lift the weight."},
    "standing-dumbbell-calf-raise": {4: "If you lose your balance, hold one dumbbell and steady yourself with the other hand on a wall or rack."},
    "seated-barbell-calf-raise": {6: "Move slowly, and don't bounce out of the bottom."},
    "single-leg-dumbbell-calf-raise": {
        1: "Hold on to something fixed, such as a bar on a rack, and stand with the ball of one foot on the handle of a dumbbell that can't roll, such as a hex dumbbell.",
        2: "Let your heel drop slowly until you feel a good stretch in the calf.",
        3: "Rise onto your toes as high as you can as you breathe out. Squeeze the calf hard at the top and hold for a second.",
        4: "Breathe in and lower slowly until your heel is below the handle.",
        5: "Finish your reps, then switch feet and do the same number.",
    },
    # Traps, forearms and neck
    "shrug": {4: "Move your shoulders straight up and down, without rolling them."},
    "dumbbell-shrug": {4: "Keep your head still and look ahead, and don't push your neck forward as you lift."},
    "cable-shrugs": {5: "Lower your shoulders all the way on every rep to get the full movement."},
    "upright-cable-row": {4: "If you feel a pinch or pain at the front of your shoulder near the top, stop lower or widen your grip."},
    "behind-the-back-barbell-shrug": {4: "Lower your shoulders all the way before each rep."},
    "wrist-curl": {7: "Use a weight you can control both ways, and don't jerk the bar to finish a rep."},
    "palms-down-wrist-curl-over-a-bench": {7: "This movement is weaker than the palms-up wrist curl, so use less weight."},
    "wrist-roller": {5: "Keep your arms up as you roll. If your shoulders tire before your forearms, use less weight."},
    "plate-pinch": {
        4: "Do the number of sets in your program, and rest between them.",
        5: "Switch hands and do the same number.",
    },
    "neck-curl": {4: "Your neck is sensitive, so start with a light plate and move slowly, without any jerking."},
    "neck-extension": {4: "If you feel sharp pain in your neck, stop the exercise at once."},
    "wrist-circles": {3: "Make the circles slow and wide, and lower your arms if your shoulders tire before your wrists."},
    # Olympic lifts
    "power-clean": {24: "Before the next lift, set your feet, grip and back again."},
    # Rewritten in the review of 2026-12-17: steps that were unsafe, out of
    # order, or described another exercise.
    "incline-cable-chest-press": {
        1: "Set the bench of the cable machine to an incline and choose a weight. Sit back against it and grasp the handles, with your upper arms about 45 degrees from your body, your elbows bent to about 90 degrees, and your head and chest up.",
        2: "Straighten your elbows to press the handles up and together, in front of your upper chest. Keep your shoulder blades pulled back.",
    },
    "suspended-row": {2: "Bend your elbows to pull your body up to the handles, and pull your shoulder blades together as you go."},
    "turkish-get-up": {
        1: "Lie on your back and press a kettlebell up until your arm is straight. Bend the knee on the same side and put that foot flat on the floor. Keep your eyes on the kettlebell and your arm locked the whole time.",
        2: "Push through the bent leg and roll onto your free elbow, then onto your hand, until you are sitting up.",
        3: "Lift your hips, sweep your straight leg back under you and kneel on it, so you are in a lunge. Stand up, then reverse each stage slowly until you are lying down again. Finish your reps, then switch arms.",
    },
    "split-squat-with-dumbbells": {1: "Put one foot forward and rest your rear foot on a bench or step behind you."},
    "hip-lift-with-band": {1: "Choose a suitable band and secure it on both sides of the rack, then lie down in the middle. If your rack doesn't have pegs, the band can be secured using heavy dumbbells or similar objects, just ensure they won't move."},
    "rowing-stationary": {
        2: "There are three phases. In the first you come forward on the rower: knees bent close to your chest, body leaning slightly forward, arms straight, holding the handle. Next, push against the foot pedals and straighten your legs first, then lean back slightly, and only then pull the handle to your upper abdomen. Most of the work should come from your legs and hips, which protects your back.",
        3: "To recover, do it in reverse: straighten your arms, lean forward from the hips, then bend your knees to slide back to the first phase.",
    },
    "deficit-romanian-deadlift": {1: "Stand on a low, stable platform, which increases the range of motion, and hold a bar at arm's length in front of you."},
    "box-jump": {3: "Step down one foot at a time, then repeat."},
    "rope-climb": {5: "To lower yourself, keep the rope between your feet, loosen them a little, and come down hand over hand. Don't slide, or the rope will burn your hands."},
    "hang-clean": {3: "Pull yourself under the bar, turning your elbows quickly forward, and catch it on the front of your shoulders with your knees bent. Then drive through your heels, with your torso upright and elbows up, until you are standing."},
}

# Corrections inside a step, as (wrong, right) pairs: typos, reversed
# breathing cues, "wrist wraps" for lifting straps. Each `wrong` must be there
# exactly once, so an upstream change stops the build rather than passing by.
EDITS: dict[str, dict[int, list[tuple[str, str]]]] = {
    "incline-barbell-bench-press": {
        2: [("on you upper", "on your upper")],
        3: [("twice as long to go down than to come up", "twice as long to go down as to come up")],
    },
    "decline-barbell-bench-press": {
        4: [("than to come up)", "as to come up")],
    },
    "incline-dumbbell-press": {
        5: [("Tip Ideally", "Tip: Ideally")],
    },
    "decline-dumbbell-bench-press": {
        4: [("as you breathe out", "as you breathe in")],
        5: [("twice as long to go down than to come up", "twice as long to go down as to come up")],
    },
    "cable-lying-fly": {
        1: [("laying", "lying")],
    },
    "smith-machine-bench-press": {
        3: [("twice as long to go down than to come up", "twice as long to go down as to come up")],
    },
    "straight-arm-dumbbell-pullover": {
        3: [("against the underside one of the sides of the dumbbell", "against the underside of the top plate")],
    },
    "cable-chest-press": {
        3: [("return to th ", "return to the ")],
    },
    "dumbbell-bench-press-with-neutral-grip": {
        3: [("until the dumbbells are to your torso", "until the dumbbells are level with your torso")],
    },
    "deadlift": {
        3: [("Think of how the soldiers in the military look when they are in standing in attention.", "Think of a soldier standing at attention.")],
    },
    "close-grip-front-lat-pulldown": {
        1: [("with a wide bar attached", "with a bar or close-grip handle attached")],
        3: [("at the chosen grip width", "with a close grip")],
    },
    "back-extension": {
        5: [("as you inhale", "as you exhale")],
    },
    "rear-delt-fly-bent-over-dumbbell": {
        1: [("To begin, lie down on an incline bench with the chest and stomach pressing against the incline.", "You do this version lying face down on an incline bench, with your chest and stomach against the pad.")],
    },
    "cable-shoulder-press": {
        3: [("over head", "overhead")],
    },
    "dumbbell-one-arm-shoulder-press": {
        1: [("as you place the dumbbells upright on top of your thighs", "with the dumbbell upright on your thigh,")],
    },
    "dumbbell-scaption": {
        1: [("should pointing up", "should point up")],
    },
    "barbell-curl": {
        1: [("The palm of your hands", "Your palms")],
    },
    "hammer-curl": {
        4: [("begin the lower", "begin to lower")],
    },
    "preacher-curl": {
        1: [("The palm of your hands", "Your palms")],
        2: [("at shoulder length", "at shoulder height")],
    },
    "standing-biceps-cable-curl": {
        1: [("The palm of your hands", "Your palms")],
    },
    "reverse-curl": {
        1: [("The palm of your hands", "Your palms")],
    },
    "zottman-curl": {
        7: [("As the dumbbells close your thighs", "As the dumbbells get close to your thighs")],
    },
    "cable-preacher-curl": {
        5: [("pilling", "pulling")],
    },
    "two-arm-dumbbell-preacher-curl": {
        1: [("at shoulder length", "at shoulder height")],
    },
    "close-grip-bench-press": {
        3: [("twice as long to go down than to come up", "twice as long to go down as to come up")],
    },
    "cable-incline-triceps-extension": {
        1: [("Lie on incline an bench", "Lie on an incline bench")],
    },
    "reverse-grip-triceps-pushdown": {
        4: [("staring position", "starting position")],
    },
    "tate-press": {
        4: [("twice as long to go down than to come up", "twice as long to go down as to come up"), ("coming down again slowly again", "coming down slowly again")],
    },
    "bodyweight-squat": {
        3: [("able,and", "able, and")],
    },
    "box-squat": {
        3: [("and you begin your descent", "as you begin your descent")],
    },
    "hack-squat": {
        6: [("pushing the floor with mainly with the heel", "pushing the platform mainly with the heel")],
    },
    "one-leg-barbell-squat": {
        1: [("Have a barbell in front of you on the floor.", "Set a barbell on a rack at shoulder height in front of you.")],
        3: [("Then lift the barbell over your head and rest it on the base of your neck. Move one foot back", "Straighten your legs to lift the bar off the rack, and step back toward the bench. Move one foot back")],
    },
    "leg-extension": {
        1: [("If the angle is less than 90-degrees then that means the knee is over the toes which in turn creates undue stress at the knee joint.", "A smaller angle puts more stress on the knee joint.")],
    },
    "leg-curl": {
        2: [("(or you can also use any of the other two stances described on the foot positioning section)", "(or turn them slightly in or out)")],
    },
    "seated-leg-curl": {
        2: [("(or you can also use any of the other two stances)", "(or turn them slightly in or out)")],
    },
    "romanian-deadlift": {
        1: [("grip that a little wider", "grip that is a little wider"), ("wrist wraps", "lifting straps")],
    },
    "dumbbell-romanian-deadlift": {
        3: [("Exhale", "Inhale")],
        4: [("Inhale", "Exhale")],
    },
    "stiff-legged-barbell-deadlift": {
        1: [("some wrist wraps", "lifting straps")],
    },
    "split-squat-with-dumbbells": {
        3: [("througout", "throughout")],
    },
    "bulgarian-split-squat": {
        1: [("To begin, place", "This version uses a Smith machine; for dumbbells, see Split Squat with Dumbbells. Place")],
    },
    "step-up": {
        3: [("placing the right foot of to next to the left foot on the initial position", "placing the right foot next to the left")],
    },
    "barbell-step-ups": {
        3: [("placing the right foot of to next to the left foot on the initial position", "placing the right foot next to the left")],
    },
    "ball-leg-curl": {
        1: [("laying", "lying")],
    },
    "hip-thrust": {
        3: [("Extend as far as possible", "Extend until your torso and thighs are in line, without arching your lower back")],
    },
    "glute-bridge": {
        2: [("driving through with your heels", "driving through your heels")],
        3: [("Extend as far as possible", "Extend until your torso and thighs are in line, without arching your lower back")],
    },
    "single-leg-glute-bridge": {
        4: [("Extend as far as possible", "Extend until your torso and thighs are in line, without arching your lower back")],
    },
    "glute-kickback": {
        1: [("should be looking forward", "should be in line with your back, looking at the floor,")],
    },
    "dead-bug": {
        5: [("your lumbar and pelvis", "your lower back and pelvis")],
    },
    "pallof-press": {
        4: [("You core", "Your core")],
    },
    "kneeling-barbell-rollout": {
        2: [("on all your hands and knees", "on your hands and knees")],
    },
    "ab-roller": {
        2: [("on all your hands and knees", "on your hands and knees")],
    },
    "crunches": {
        3: [("down in the floor", "into the floor")],
    },
    "decline-crunch": {
        3: [("down in the bench", "into the bench")],
    },
    "reverse-crunch": {
        3: [("While inhaling", "While exhaling")],
        4: [("while exhaling", "while inhaling")],
    },
    "russian-twist": {
        4: [("while breathing out", "while breathing in")],
    },
    "standing-cable-wood-chop": {
        6: [("Return to the neutral position", "Return to the high starting position")],
    },
    "air-bike": {
        1: [("to not strain with the neck", "not to strain your neck")],
        5: [("bring closer your left elbow to", "bring your left elbow closer to")],
    },
    "cross-body-crunch": {
        3: [("while bring your", "while bringing your")],
    },
    "flat-bench-lying-leg-raise": {
        3: [("As you keep your legs extended, straight as possible with your knees slightly bent but locked raise your legs", "Keeping your legs almost straight, with the same slight bend in your knees, raise them")],
    },
    "hanging-pike": {
        1: [("wrist wraps", "lifting straps")],
    },
    "pallof-press-with-rotation": {
        4: [("You core", "Your core")],
        5: [("until you get a full quarter rotation", "as far as you comfortably can")],
    },
    "stomach-vacuum": {
        3: [("try to breathe normally", "take small, shallow breaths while you keep your stomach pulled in")],
    },
    "calf-raise": {
        3: [("position by a second", "position for a second")],
    },
    "standing-calf-raise-barbell": {
        4: [("position by a second", "position for a second")],
    },
    "calf-press-on-the-leg-press-machine": {
        3: [("position by a second", "position for a second")],
    },
    "donkey-calf-raises": {
        3: [("position by a second", "position for a second")],
    },
    "shrug": {
        1: [("wrist wraps", "lifting straps")],
    },
    "wrist-roller": {
        3: [("to the bar", "to the roller")],
        4: [("reached the bar", "reached the roller")],
    },
    "farmers-walk": {
        1: [("the farmers walk", "the farmer's walk")],
    },
    "kettlebell-sumo-high-pull": {
        1: [("Keep your chest and head up", "Keep your back flat and your chest and head up")],
    },
    "knee-tuck-jump": {
        3: [("ensure a good land be re-extending your legs, absorbing impact through be allowing the knees to rebend", "straighten your legs before you land, and let your knees bend to absorb the impact")],
    },
    "inchworm": {
        5: [("by hour hands", "by your hands")],
    },
    "wide-grip-barbell-bench-press": {
        1: [("The bar will be perpendicular to the torso and the floor.", "Your arms will be perpendicular to the floor.")],
        3: [("twice as long to go down than to come up", "twice as long to go down as to come up")],
    },
    "smith-machine-decline-press": {
        1: [("above your chest", "above your lower chest")],
    },
    "one-arm-dumbbell-bench-press": {
        4: [("the weights", "the weight"), ("balance", "balanced")],
        5: [("the dumbbells", "the dumbbell"), ("Lock your arms", "Lock your arm"), ("twice as long to go down than to come up", "twice as long to go down as to come up")],
    },
    "feet-elevated-push-up": {
        1: [("about 36 inches apart from each other", "slightly wider than shoulder width")],
    },
    "weighted-pull-up": {
        1: [("extended in front of you", "extended above you")],
        3: [("yourshoulder", "your shoulder")],
    },
    "incline-bench-pull": {
        5: [("the dumbbells", "the bar")],
    },
    "seated-one-arm-cable-row": {
        3: [("the bar", "the handle")],
        4: [("the handles", "the handle")],
    },
    "seated-barbell-overhead-press": {
        2: [("correct grip length", "correct grip width"), ("Hold at about shoulder level and slightly in front of your head", "Hold it above your shoulders, slightly in front of your head")],
    },
    "plate-front-raise": {
        1: [("extended and locked with a slight bend", "extended with a slight bend")],
    },
    "shoulder-external-rotation": {
        2: [("Bend the elbows of the arm", "Bend the elbow of the arm")],
        3: [("Now bend the elbow", "Keep the elbow bent")],
        4: [("and the torso pointing towards the ceiling", "and points at the ceiling, or as far as you can without pain")],
    },
    "barbell-rear-delt-row": {
        1: [("(higher than shoulder width)", "(wider than shoulder width)")],
    },
    "alternating-standing-dumbbell-curl": {
        2: [("the palm of the hands until they are", "your palm until it is"), ("the dumbbells are at", "the dumbbell is at")],
    },
    "incline-hammer-curl": {
        1: [("You should pressed firmly against he back", "Press your back firmly against the pad,")],
    },
    "seated-barbell-wrist-curl": {
        1: [("your palms facing down", "your palms facing up")],
        3: [("your palms down", "your palms up")],
        5: [("curl bar up", "curl the bar up"), ("for a second and Tip:", "for a second. Tip:")],
    },
    "jefferson-squat": {
        2: [("Stand in the middle of the bar length wise", "Straddle the middle of the bar")],
        7: [("your elbows locked with a slight bend", "your arms straight")],
    },
    "sissy-squat": {
        1: [("toes raised", "heels raised")],
    },
    "chair-squat": {
        1: [("To begin, first set the bar", "This exercise needs a Smith machine. First set the bar")],
    },
    "standing-long-jump": {
        3: [("out in front you", "out in front of you")],
    },
    "good-morning-off-pins": {
        2: [("and you are standing", "until you are standing")],
    },
    "wide-stance-stiff-leg-deadlift": {
        2: [("Begin the movement be engaging", "Begin the movement by engaging")],
    },
    "seated-barbell-calf-raise": {
        3: [("over your upper thighs about 3 inches above your knees", "across your thighs, a little above your knees")],
    },
    "barbell-ab-rollout": {
        1: [("hands of the floor", "hands on the floor"), (" on each side) instead", " on each side)")],
    },
    "toe-touch": {
        4: [("while perform this", "while performing this")],
    },
    "standing-cable-lift": {
        5: [("Keep your back straight and your arms close to your body", "Keep your back straight")],
    },
    "weighted-plate-twist": {
        1: [("Lie down on the floor", "Sit on the floor")],
        2: [("keep you balanced turning this exercise", "keep you balanced during this exercise")],
    },
    "power-clean": {
        5: [("Inhale during this phase.", "Take a deep breath, brace, and hold it until you catch the bar.")],
        6: [(" as you exhale", ""), ("stretching the hamstrings.", "stretching the hamstrings).")],
        8: [("As the bar raises", "As the bar rises")],
        10: [(" Tip: You will hold your breath until the next phase.", "")],
        11: [("Inhale and then forcefully", "Forcefully")],
        13: [(" Exhale during this portion of the movement.", "")],
        18: [("Once the arms are under the bar, inhale and then lift your elbows", "Once the arms are under the bar, lift your elbows")],
    },
    "power-snatch": {
        3: [("the hips knees and ankles", "the hips, knees and ankles")],
        5: [("over head", "overhead")],
    },
    "snatch": {
        1: [("resting right above the connection between the toes and the rest of the foot", "over the middle of your feet")],
        5: [("Lift your shoulders back in a shrugging movement", "Shrug your shoulders up")],
    },
    "clean-and-jerk": {
        7: [("the heels create as much speed", "the heels to create as much speed")],
        8: [("athletes effort", "athlete's effort")],
    },
    "split-jerk": {
        2: [("the heels create as much speed", "the heels to create as much speed")],
    },
    "barbell-floor-press": {
        1: [("pulled together; pull", "pulled together, pull")],
    },
    "pin-press": {
        3: [("lift your shoulder off", "lift your shoulders off")],
    },
    "board-press": {
        2: [("lift your shoulder off", "lift your shoulders off")],
    },
    "barbell-guillotine-bench-press": {
        3: [("twice as long to go down than to come up", "twice as long to go down as to come up")],
    },
    "seated-good-morning": {
        2: [("and you begin your descent", "as you begin your descent")],
        4: [("torso it upright", "torso is upright")],
    },
    "two-arm-long-bar-row": {
        3: [(" and put your other hand on your knee", "")],
        5: [("I recommend using", "use")],
    },
    "barbell-bench-mid-row": {
        3: [("ensuring to go", "making sure to go")],
    },
    "barbell-front-raise": {
        1: [("a closer than shoulder width grip apart from each other", "a grip narrower than shoulder width")],
    },
    "behind-the-back-barbell-shrug": {
        1: [("wrist wraps", "lifting straps")],
    },
    "close-grip-ez-bar-curl": {
        1: [("The palm of your hands", "Your palms")],
    },
    "wide-grip-barbell-curl": {
        1: [("The palm of your hands", "Your palms"), ("at the wide outer handle", "with a grip wider than your shoulders")],
    },
    "reverse-barbell-preacher-curl": {
        4: [("until your upper arms are extended", "until your arms are straight")],
    },
}

# Sentences added to the end of a step: the switch to the other side, and
# cues the step needs to be safe.
ADDED: dict[str, dict[int, str]] = {
    "split-squat-with-dumbbells": {4: "Finish your reps, then switch legs."},
    "one-arm-lat-pulldown": {4: "Finish your reps, then switch arms."},
    "kneeling-single-arm-high-pulley-row": {4: "Finish your reps, then switch arms."},
    "kettlebell-arnold-press": {3: "Finish your reps, then switch arms."},
    "external-rotation-with-band": {5: "Finish your reps, then switch sides."},
    "kettlebell-one-legged-deadlift": {3: "Finish your reps, then switch legs."},
    "single-leg-glute-bridge": {4: "Finish your reps, then switch legs."},
    "hip-extension-with-bands": {4: "Finish your reps, then switch legs."},
    "monster-walk": {2: "Keep your knees slightly bent and your feet apart the whole time, so the bands stay tight."},
    "platform-hamstring-slides": {
        3: "Press your heel into the floor as you pull it back.",
        4: "Finish your reps, then switch legs.",
    },
    "bicycling-stationary": {2: "Sit upright, with a slight bend in the knee at the bottom of each turn, and pedal at a steady pace."},
    "elliptical-trainer": {2: "Stand tall, keep your feet flat on the pedals, and move your legs and the handles in a smooth, steady stride."},
    "smith-machine-decline-press": {1: "Hook your legs under the pads before you take the bar."},
    "smith-machine-pistol-squat": {5: "Finish your reps, then switch legs."},
    "tire-flip": {1: "Keep your hips low, your back flat and your arms straight."},
    "clean-pull": {3: "Finish with a shrug, then lower the bar to the floor under control."},
    "power-snatch": {5: "Lower the bar to your thighs under control, then to the floor."},
    "snatch": {7: "Lower the bar to your thighs under control, then to the floor."},
    "barbell-guillotine-bench-press": {1: "The bar comes down toward your neck, so use less weight than your normal bench press and always have a spotter."},
    "one-arm-long-bar-row": {5: "Finish your reps, then switch arms."},
    "barbell-bench-mid-row": {1: "Use a wide, stable bench and a light weight."},
}


def edit_steps(slug: str, steps: list[str]) -> list[str]:
    """The steps as the app shows them. Never changes how many there are."""
    if slug in OWN_STEPS:
        if steps:
            raise SystemExit(f"{slug}: upstream has steps now; drop it from OWN_STEPS")
        return list(OWN_STEPS[slug])

    edited = []
    for step in steps:
        for pattern, replacement in RULES:
            step = pattern.sub(replacement, step)
        edited.append(step.strip())

    for number, text in STEPS.get(slug, {}).items():
        if not 1 <= number <= len(edited):
            raise SystemExit(f"{slug}: STEPS replaces step {number}, which does not exist")
        edited[number - 1] = text

    for number, pairs in EDITS.get(slug, {}).items():
        for wrong, right in pairs:
            found = edited[number - 1].count(wrong)
            if found != 1:
                raise SystemExit(f"{slug}: step {number} has {wrong!r} {found} times, not once")
            edited[number - 1] = edited[number - 1].replace(wrong, right)

    for number, text in ADDED.get(slug, {}).items():
        edited[number - 1] = f"{edited[number - 1]} {text}"

    blank = [i + 1 for i, step in enumerate(edited) if not step]
    if blank:
        raise SystemExit(f"{slug}: the edits leave step {blank} empty")
    return edited


def check_slugs(slugs: set[str]) -> None:
    """Every edit must name an exercise that ships."""
    unknown = sorted((set(OWN_STEPS) | set(STEPS) | set(EDITS) | set(ADDED)) - slugs)
    if unknown:
        raise SystemExit(f"exercise_text_en.py names no curated exercise: {unknown}")
