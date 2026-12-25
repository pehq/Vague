# Telemetry

`Core.Telemetry` provides a bounded in-memory queue. `Telemetry.Log(eventType, data)` appends an event containing a generated `event_id`, Unix-millisecond timestamp, `game.JobId`, `game.PlaceId`, `game.GameId`, and the supplied `data` table.

The queue is capped at 1,000 events. When full, the oldest event is removed before the new event is appended. `Telemetry.GetDroppedEvents()` reports how many events have been discarded this way; `Telemetry.GetQueue()` returns the live queue table.

`Core.TelemetryHooks.Attach(gun)` subscribes to a gun's `Fired`, `ReloadStarted`, and `StateChanged` signals and logs weapon-fire, projectile, reload, and ammunition-change events. The hooks only enqueue data; this module does not transmit it to an external database or service.
