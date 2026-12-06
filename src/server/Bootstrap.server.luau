--!strict

-- Milestone 0 boot script. Milestone 1 replaces this with the service wiring.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hello = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hello"))

print(Hello.greet("server"))
