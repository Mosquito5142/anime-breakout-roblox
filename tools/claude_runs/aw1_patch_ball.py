import sys; sys.path.insert(0,'tools/claude_runs')
from aw1_patch_server import F
b=F('src/Client/BallView.client.luau')
b.R('local CameraRig = require(script.Parent:WaitForChild("CameraRig"))\n','local AwakeningFX = require(script.Parent:WaitForChild("AwakeningFX"))\nlocal CameraRig = require(script.Parent:WaitForChild("CameraRig"))\n')
b.R('		views[part :: any] = nil\n','		views[part :: any] = nil\n		AwakeningFX.Drop(part)\n')
b.R('				(v.halo :: BasePart).Transparency = 1\n				continue\n','				(v.halo :: BasePart).Transparency = 1\n				AwakeningFX.Follow(part, v.pos, part.Size.X / 2, false)\n				continue\n')
b.R('			tornado(v, mode ==','			AwakeningFX.Follow(part, v.pos, part.Size.X / 2, not v.rig.puppet)\n			tornado(v, mode ==')
b.save()
