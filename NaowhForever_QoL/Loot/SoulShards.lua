-- SoulShards.lua: which Soul Shards in the plain bags are over the number to keep, for Bag Space to offer.
local ns = _G.NaowhForever

local S = ns.QoLSettings

local SOUL_SHARD = 6265

local Shards = {}
ns.SoulShards = Shards

Shards.KEEP_RANGE = { 0, 40, 1 }

local keep, seen = nil, 0

function Shards.Begin()
    keep = S.Get("bagSpaceShards") and S.Get("bagSpaceShardKeep") or nil
    seen = 0
end

function Shards.Over(itemID, count)
    if not keep or itemID ~= SOUL_SHARD then return false end
    local before = seen
    seen = seen + count
    return before >= keep
end
