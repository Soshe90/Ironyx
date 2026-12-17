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
    "close-grip-front-lat-pulldown": {6: "Pull the bar only as far as your upper chest, not down to your stomach."},
    "underhand-cable-pulldowns": {6: "Start each rep with your arms straight, and don't cut the range short at the top."},
    "v-bar-pulldown": {6: "Use a weight you can hold for a second at the bottom. If you can't, go lighter."},
    "pull-up": {5: "Don't kick or swing to reach the bar. Stop when you can't do another clean rep."},
    "chin-up": {5: "If you can't reach the bar, use a resistance band or an assisted pull-up machine."},
    "straight-arm-pulldown": {5: "Don't bend your elbows to pull the weight. If you need to, go lighter."},
    "back-extension": {6: "If you can't come up without swinging, put the plate down and use only your body weight."},
    "elevated-cable-rows": {7: "Don't swing your torso back to pull. If you need to, use less weight."},
    "inverted-row-with-straps": {4: "Keep your hips up in line with your body. If that is hard, move your feet closer to the anchor point so you lean less."},
    "incline-bench-pull": {7: "If you have to lift your chest off the bench to finish the rep, use less weight."},
    "seated-one-arm-cable-row": {6: "Finish your reps with your left hand, then do the same number with your right."},
    "superman": {4: "Look at the floor with your neck in line with your back, and don't throw your head up."},
    "reverse-hyperextension": {5: "Move the weight with your glutes and hamstrings, and don't let it swing on momentum."},
    "two-arm-long-bar-row": {6: "Don't raise your torso to help the pull. If you need to, use less weight."},
    "bent-arm-barbell-pullover": {5: "Don't go further behind your head than your shoulders can take without pain."},
    # Shoulders
    "overhead-press": {6: "Keep your stomach and glutes tight for the whole set, and don't lean back to press the bar."},
    "dumbbell-overhead-press": {6: "Keep your back against the pad and your stomach tight, and don't arch your lower back to press the weight."},
    "seated-dumbbell-press": {6: "Lower the dumbbells to shoulder level on every rep to get the full range."},
    "arnold-press": {5: "Make the turn and the press one smooth movement, without stopping halfway."},
    "machine-shoulder-military-press": {5: "Keep your back on the pad for the whole set, and don't let the weights bang between reps."},
    "handstand-push-ups": {5: "If you lose control on the way down, end the set. Don't chase reps at the risk of your head and neck."},
    "lateral-raise": {4: "If you have to swing your body to lift, the weight is too heavy."},
    "seated-side-lateral-raise": {4: "Don't shrug your shoulders toward your ears as you lift. Let the sides of your shoulders do the work."},
    "cable-lateral-raise": {7: "Throughout the exercise, keep your upper arms perpendicular to your torso and your elbows bent at the same angle, between 10 and 30 degrees."},
    "front-dumbbell-raise": {4: "Keep alternating until you have done the same number of reps with each arm."},
    "rear-delt-fly-bent-over-dumbbell": {6: "Use a light weight you can control. If you lift your chest off the bench to finish the rep, it is too heavy."},
    "upright-row": {4: "Don't lift the bar above your chin. If your shoulder hurts, end the set and use less weight."},
    "dumbbell-one-arm-shoulder-press": {6: "Finish your reps, then switch arms and do the same number."},
    "lateral-raise-with-bands": {4: "If you have to sway your torso to lift, stand so the band has less tension."},
    "front-cable-raise": {5: "Finish your reps with this arm, then switch to the right."},
    "cable-internal-rotation": {5: "Finish your reps, then switch sides and do the same number with the other arm."},
    "cuban-press": {5: "Use a light weight, because the rotation loads small muscles in the shoulder."},
    "seated-barbell-overhead-press": {5: "Keep your back against the pad, and don't arch your lower back to press the bar."},
    "plate-front-raise": {4: "If your torso leans back to get the plate up, choose a lighter plate."},
    "cable-rear-delt-row": {6: "Don't lean back to finish the pull. Keep your torso still and let your shoulders and arms work."},
    "lying-rear-delt-raise": {5: "Finish your reps. If you are working one arm at a time, switch and do the same number."},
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
    "parallel-bar-dip": {4: "If the front of your shoulder hurts at the bottom, don't go that deep."},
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
    "barbell-hack-squat": {4: "Keep the bar against your legs the whole time. If it drifts away, it pulls you backward."},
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
    "sit-up": {5: "Lower under control instead of dropping to the floor, then start the next rep."},
    "decline-crunch": {6: "The steeper the bench, the harder the exercise. Start with a slight angle and raise it once the movement feels solid."},
    "reverse-crunch": {5: "Lift your hips with your abs, and lower your legs slowly without swinging."},
    "cable-crunch": {6: "Don't sit back on your heels to pull the weight. Your hips stay still and your abs curl your torso."},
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
    "single-leg-dumbbell-calf-raise": {5: "Finish your reps, then switch feet and do the same number."},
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

    blank = [i + 1 for i, step in enumerate(edited) if not step]
    if blank:
        raise SystemExit(f"{slug}: the edits leave step {blank} empty")
    return edited


def check_slugs(slugs: set[str]) -> None:
    """Every edit must name an exercise that ships."""
    unknown = sorted((set(OWN_STEPS) | set(STEPS)) - slugs)
    if unknown:
        raise SystemExit(f"exercise_text_en.py names no curated exercise: {unknown}")
