"""Row requests for every remaining Elias motion (sprite-gen component rows), plus the attack fixes."""
import json
from pathlib import Path
HERE = Path(__file__).parent

STOWED = {
 'run': {'frames': 8, 'fps': 12, 'loop': True, 'action': (
   "A fast sprint cycle in 8 frames, the Arc Cutter staying clipped on his back the whole time and both hands empty. "
   "Frame 1: the right foot lands ahead of the hips on the heel, right knee slightly bent, left leg pushing off behind on the toes. "
   "Frame 2: the down position, weight on the right leg with the knee bent, the body at its lowest, the left knee swinging forward. "
   "Frame 3: passing, the left knee driving forward and up to hip height, the right leg straightening to push off. "
   "Frame 4: flight, both feet off the ground, the left knee high in front, the right leg stretched back with the foot no higher than the knee. "
   "Frames 5 to 8 repeat frames 1 to 4 with the legs swapped (the left foot lands, then the right knee drives). "
   "In every frame: the trunk leans forward about 15 degrees, the head level, the arms pump opposite to the legs with the elbows bent about 90 degrees, "
   "the scarf streams back. Never a high back kick.")},
 'run_b': {'frames': 8, 'fps': 12, 'loop': True, 'action': (
   "A second take of the same fast sprint cycle in 8 frames (contact, down, passing, flight, then the same with the legs swapped), "
   "the Arc Cutter clipped on his back and both hands empty, a strong forward lean of about 15 degrees, long powerful strides, "
   "a short flight phase with both feet off the ground, the trailing foot lifting only to knee height, the arms pumping hard with "
   "the elbows bent about 90 degrees, the scarf streaming back.")},
 'run_start': {'frames': 3, 'fps': 12, 'loop': False, 'action': (
   "Starting to sprint from standing, the tool on his back. Frame 1: he drops his weight and leans forward, the right foot pushing. "
   "Frame 2: the first explosive step, the left knee driving forward, arms swinging. Frame 3: already in a full forward-leaning sprint stride.")},
 'run_stop': {'frames': 4, 'fps': 12, 'loop': False, 'action': (
   "Braking out of a sprint, the tool on his back. Frame 1: the front foot planted far ahead, heel digging in, body leaning back, arms thrown forward. "
   "Frame 2: skidding with knees bent, still leaning back. Frame 3: the back foot steps up, body coming upright. Frame 4: standing, settling into the relaxed idle.")},
 'turn': {'frames': 2, 'fps': 12, 'loop': False, 'action': (
   "Reversing out of a sprint, the tool on his back. Frame 1: braking hard, the front foot planted ahead, body leaning back, knees bent. "
   "Frame 2: crouched low pushing off the front foot, the body's weight shifting back over the rear foot, ready to sprint the other way.")},
 'crouch': {'frames': 2, 'fps': 12, 'loop': False, 'action': (
   "Ducking in place, the tool on his back. Frame 1: halfway down, knees bending, trunk leaning forward. "
   "Frame 2: full crouch, knees deeply bent, both boots flat, trunk leaning forward about 25 degrees, the left bracer forearm raised as a guard, "
   "the head no higher than two thirds of his standing height.")},
 'slide': {'frames': 5, 'fps': 12, 'loop': False, 'action': (
   "A feet-first low slide used as the dodge, the tool on his back; never a roll or a flip. Frame 1: dropping into the slide out of a run, the right leg reaching forward, "
   "the left knee folding down. Frame 2: full slide, the right leg straight forward along the floor, the left shin flat under him, trunk leaning back about 30 degrees, "
   "the bracer forearm up in front of the face, the head no higher than 60 percent of his standing height. Frame 3: still sliding, the scarf streaming back. "
   "Frame 4: rising, weight rolling forward over the folded leg. Frame 5: back on his feet in a forward-leaning run stance.")},
 'jump': {'frames': 5, 'fps': 12, 'loop': False, 'action': (
   "A quick low jump with no wind-up, the tool on his back. Frame 1: push-off, one leg extending, arms swinging up. Frame 2: rising, body stretched, one knee up. "
   "Frame 3: apex, knees drawn up a little, arms out for balance. Frame 4: falling, legs reaching down, scarf blown up. Frame 5: landing, knees bent absorbing the impact.")},
 'double_jump': {'frames': 4, 'fps': 12, 'loop': False, 'action': (
   "The second jump in mid-air, no floor contact, the tool on his back. Frame 1: both legs kicked straight down together, toes pointed, arms flung down and back. "
   "Frame 2: knees pulled up high toward the chest. Frame 3: unfolding, legs coming down. Frame 4: falling, legs reaching down, arms out.")},
 'heavy_land': {'frames': 3, 'fps': 12, 'loop': False, 'action': (
   "Heavy landing from a high fall, the tool on his back. Frame 1: impact, knees deeply bent, boots wide and flat, trunk forward about 30 degrees, the left bracer hand touching the floor, "
   "the scarf thrown forward. Frame 2: holding the crouch, starting to push up. Frame 3: rising into a half crouch, ready to run.")},
 'push': {'frames': 4, 'fps': 12, 'loop': False, 'action': (
   "A defensive shove with the left bracer, the tool stays on his back. Frame 1: the bracer forearm pulled back across the chest, weight back. "
   "Frame 2: the shove, the bracer forearm thrust forward at chest height, front foot stepping in, trunk leaning in about 12 degrees. "
   "Frame 3: holding the extended shove. Frame 4: pulling back to the relaxed stance.")},
 'pulse': {'frames': 5, 'fps': 12, 'loop': False, 'action': (
   "Firing a pulse from the left bracer, the tool stays on his back. Frame 1: raising the left arm. Frame 2: aiming, the left arm straight forward at shoulder height, feet planted wide. "
   "Frame 3: the shot, the arm kicking up slightly from the recoil, shoulders pushed back. Frame 4: steadying the arm. Frame 5: lowering the arm to the relaxed stance. "
   "No projectile and no glow are drawn.")},
 'hurt': {'frames': 3, 'fps': 12, 'loop': False, 'action': (
   "Getting hit from the front, the tool on his back. Frame 1: the flinch, head snapped back, shoulders hunched, one foot sliding back. "
   "Frame 2: staggering back, knees bent, the bracer arm up protecting the face. Frame 3: recovering his balance.")},
 'death': {'frames': 6, 'fps': 10, 'loop': False, 'action': (
   "Dying, never spinning or flipping, the tool on his back. Frame 1: a final hit, body jolted back. Frame 2: the knees buckle. Frame 3: kneeling, slumping forward. "
   "Frame 4: falling forward toward the floor, the arms limp. Frame 5: lying face down on the floor along the ground line. Frame 6: still on the floor, the scarf settled.")},
 'interact': {'frames': 3, 'fps': 8, 'loop': False, 'action': (
   "Using a wall terminal in front of him, the tool on his back. Frame 1: stepping up and raising the left bracer forearm. "
   "Frame 2: the bracer held up at chest height toward the terminal, reading it, the right hand relaxed. Frame 3: the same pose with the head tilted slightly, a small change for a two-frame loop.")},
 'draw_slash': {'frames': 6, 'fps': 12, 'loop': False, 'action': (
   "Draw-slash out of the stowed carry. In frames 1 and 2 the Arc Cutter is still clipped on his back exactly as in the reference: the C-shaped head visible behind his left "
   "shoulder and the grip end behind his right hip. Frame 1: he reaches back with the right hand to that grip behind his right hip, knees bending, the left bracer forearm forward as a guard. "
   "Frame 2: his right hand closes on the grip and starts ripping the tool off his back, the head still behind his shoulder. "
   "Frame 3: the tool ripped free in a low backhand arc, the cutting head trailing low behind his hip. "
   "Frame 4: the slash at full extension in a low forward lunge, the tool swung up from low to chest height in front. "
   "Frame 5: follow-through, the tool high in front above his head, body stretched forward, scarf trailing back. "
   "Frame 6: armed ready stance, the tool held in front at waist height pointing forward, knees slightly bent.")},
}
ARMED = {
 'slash2': {'frames': 7, 'fps': 12, 'loop': False, 'action': (
   "Second hit, a big forehand horizontal slash with a full wind-up. Frame 1: from the armed stance he steps the back foot in. "
   "Frame 2: the tool drawn far back past his rear hip, torso coiled away, weight on the back leg. "
   "Frame 3: unwinding, hips turning forward, the tool coming forward low. "
   "Frame 4: the slash at chest height, the tool level in front at full reach, the front foot stepping in, the left bracer arm pulled back for balance. "
   "Frame 5: follow-through, the tool swept on past his front side, torso twisted. "
   "Frame 6: the tool swept back past his hip, back heel lifted. Frame 7: armed ready stance, the tool in front at waist height.")},
 'stow': {'frames': 5, 'fps': 12, 'loop': False, 'action': (
   "Putting the Arc Cutter away on his back. Frame 1: from the armed stance he lifts the tool. Frame 2: the right arm swings the tool up and back over his right shoulder, "
   "elbow high, the C-shaped head behind his head. Frame 3: clipping it onto the diagonal harness strap, the head settling behind his left shoulder. "
   "Frame 4: the right hand letting go, the tool stowed on his back. Frame 5: relaxed standing idle with both hands empty, the tool on his back.")},
}
for name, states in (('stowed', STOWED), ('armed', ARMED)):
    json.dump({'states': states}, open(HERE / f'req_v2_{name}.json', 'w'), indent=1)
    print(name, len(states), 'rows', sum(s['frames'] for s in states.values()), 'frames')
