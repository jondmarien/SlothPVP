--!strict
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local Sim = require(game.ReplicatedStorage.SlothModules).Simulation
Run:BindToSimulation(function(dt)
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local b = c and Sim.body(c)
		if b and Run:GetPredictionStatus(b.root) ~= Enum.PredictionStatus.None then
			Sim.playerStep(p, b, dt)
		end
	end
end, Enum.StepFrequency.Hz60)
