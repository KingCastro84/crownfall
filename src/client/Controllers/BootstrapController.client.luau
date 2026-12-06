--!strict

-- Milestone 0 client boot check. Controllers live under StarterPlayerScripts
-- so the same greeting proves the client tree is mapped correctly.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hello = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hello"))

print(Hello.greet("client"))
