--!strict
-- Client attack input and swing presentation: plays the swing animation/VFX immediately for responsiveness.
-- Fallback netcode only: sends Remotes.SwingRequest to the server, which validates and resolves the hit.
-- Under Server Authority the server reads the Attack InputAction directly (see docs/m1-prompt.md section 3).

-- TODO: bind Attack with the Input Action System: ReplicatedStorage.Inputs.PlayContext.Attack (InputAction, Type Bool),
--       with KeyboardBinding (MouseLeftButton), GamepadBinding (ButtonX) and TouchBinding (UIButton = the HUD Attack button).
--       Listen to Attack.Pressed on the client; do not use ContextActionService (being sunset).
-- TODO: local swing feedback per weapon; never decide hits on the client.
