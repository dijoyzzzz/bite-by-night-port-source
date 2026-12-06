local PlayerManager = {}

-- <- Services -> --
local ReplicatedStorage = game:GetService('ReplicatedStorage');
local Players = game:GetService('Players');

-- <- Modules -> --
local RankTranslation = require('@game/ReplicatedStorage/Modules/Misc/RankTranslations');
local BBNConfig = require('@game/ServerStorage/BBNConfig');

-- <- Public Functions -> --
function PlayerManager.__PlayerAdded(Player: Player): ()
end

-- <- Return -> --
return PlayerManager