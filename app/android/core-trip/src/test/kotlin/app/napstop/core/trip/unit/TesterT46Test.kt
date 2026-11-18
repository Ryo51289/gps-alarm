package app.napstop.core.trip.unit

import app.napstop.core.trip.Alarm
import app.napstop.core.trip.AlarmReason
import app.napstop.core.trip.EngineParams
import app.napstop.core.trip.EngineParamsFactory
import app.napstop.core.trip.JNumber
import app.napstop.core.trip.distanceM
import app.napstop.core.trip.harness.CaseRun
import app.napstop.core.trip.harness.Checks
import app.napstop.core.trip.harness.RunOpts
import app.napstop.core.trip.harness.Suite
import app.napstop.core.trip.harness.TraceModel
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.io.File
import java.util.concurrent.Callable

/**
 * T46 (tester): the Smart minutes chosen on screen 3 reach the Kotlin engine as Dart builds them (Remote Config + appended
 * `"smartTargetS":N`), and the engine wakes the user at the chosen minutes on the shared traces, beyond TR08 / TR45 / TR10.
 * Report: build/core-trip/napstop/t46-tester.txt (times and distances only, no coordinates).
 */
class TesterT46Test {
    private val outDir = Suite.outDir.apply { mkdirs() }

    private fun trace(id: String): TraceModel = Suite.traces.first { it.id == id }

    /** First alarm (t, reason) of every sampling key of [traceId]/smart with `smartTargetS` = [targetS]. */
    private fun firstAlarms(traceId: String, targetS: Int): List<Triple<String, Int, AlarmReason>> {
        val tr = trace(traceId)
        val model = tr.cases.first { it.id == "smart" }.model!!
        val opts = RunOpts(probes = false, paramOverrides = mapOf("smartTargetS" to JNumber(targetS.toString())))
        return Suite.keysOf(tr, model).map { k -> Suite.pool.submit(Callable { k to CaseRun.run(tr, model, k, opts) }) }
            .map { it.get() }
            .map { (k, r) ->
                val a = Checks.events(r).first { it.e is Alarm }
                Triple(k.mode, a.t, (a.e as Alarm).reason)
            }
    }

    @Test
    fun `T46 Dart-built engineParamsJson parses on Kotlin to the chosen minutes, other keys kept, never malformed`() {
        // Exact outputs of engineParamsJsonForTrip (Dart tests T46-U08..U12, T46-W02 and the tester cases).
        val cases = listOf(
            "{\"smartTargetS\":300}" to 300,
            "{\"smartTargetS\":600}" to 600,
            "{\"smartTargetS\":900}" to 900,
            "{\"smartTargetS\":900,\"smartTargetS\":300}" to 300,
            "{\"preAlertLeadS\":2400,\"smartTargetS\":600}" to 600,
            "{\"smartTargetS\":1200, \"x\":[1,{\"y\":2}] ,\"smartTargetS\":900}" to 900,
            "{\"preAlertLeadS\":2400,\"smartTargetS\":1200,\"smartTargetS\":900}" to 900,
            // Remote Config value out of range or of the wrong type, then the appended chip value.
            "{\"smartTargetS\":5000,\"smartTargetS\":900}" to 900,
            "{\"smartTargetS\":\"x\",\"smartTargetS\":600}" to 600,
            "{\"smartTargetS\":299.5,\"smartTargetS\":900}" to 900,
            // Escaped key in the Remote Config part: same key after unescaping, the appended one still wins.
            "{\"smart\\u0054argetS\":1200,\"smartTargetS\":300}" to 300,
            // Whitespace kept byte for byte before the appended member.
            "{\t\"snoozeS\" : 120\r\n,\"smartTargetS\":900}" to 900,
        )
        val fails = ArrayList<String>()
        for ((json, want) in cases) {
            val p = EngineParamsFactory.parseOverrides(json)
            if (p.malformed) fails += "$json: malformed"
            if (p.params.smartTargetS != want) fails += "$json: smartTargetS ${p.params.smartTargetS}, want $want"
            if ("smartTargetS" in p.rejected) fails += "$json: smartTargetS rejected"
        }
        assertEquals(2400, EngineParamsFactory.fromOverrides("{\"preAlertLeadS\":2400,\"smartTargetS\":1200,\"smartTargetS\":900}").preAlertLeadS)
        assertEquals(120, EngineParamsFactory.fromOverrides("{\t\"snoozeS\" : 120\r\n,\"smartTargetS\":900}").snoozeS)
        // Same params as the fixture cases that pin the minutes (TR45 smart_15, TR08 smart, TR45 smart_10).
        assertEquals(EngineParams(smartTargetS = 900), EngineParamsFactory.fromOverrides("{\"smartTargetS\":1200,\"smartTargetS\":900}"))
        assertEquals(EngineParams(), EngineParamsFactory.fromOverrides("{\"smartTargetS\":900,\"smartTargetS\":300}"))
        assertEquals(EngineParams(smartTargetS = 600), EngineParamsFactory.fromOverrides("{\"smartTargetS\":600}"))
        assertTrue(fails.isEmpty()) { fails.joinToString("\n") }
    }

    /**
     * Train (PRD §1: ±1 min): with 5 / 10 / 15 min the first alarm is SMART_TIME in [A − N·60 − 60, A − N·60 + 60] on every
     * sampling key, and a larger choice never rings later than a smaller one (more minutes = earlier, never the reverse).
     */
    @Test
    fun `T46 train_hn_dh smart 5 10 15 - SMART_TIME at A minus N min within 1 min, monotonic`() {
        val a = trace("train_hn_dh").arrivalT
        val lines = ArrayList<String>()
        val fails = ArrayList<String>()
        val byMin = LinkedHashMap<Int, List<Triple<String, Int, AlarmReason>>>()
        for (m in listOf(5, 10, 15)) {
            val res = firstAlarms("train_hn_dh", m * 60)
            byMin[m] = res
            for ((mode, t, reason) in res) {
                lines += "train_hn_dh smart $m min $mode: first alarm $reason at A${t - a}"
                if (reason != AlarmReason.SMART_TIME) fails += "$m min $mode: reason $reason"
                if (t < a - m * 60 - 60 || t > a - m * 60 + 60) fails += "$m min $mode: A${t - a} outside [A-${m * 60 + 60}, A-${m * 60 - 60}]"
            }
        }
        for (mode in byMin.getValue(5).map { it.first }) {
            val t5 = byMin.getValue(5).first { it.first == mode }.second
            val t10 = byMin.getValue(10).first { it.first == mode }.second
            val t15 = byMin.getValue(15).first { it.first == mode }.second
            if (!(t15 < t10 && t10 < t5)) fails += "$mode: not monotonic 15=$t15 10=$t10 5=$t5"
        }
        File(outDir, "t46-tester.txt").appendText(lines.joinToString("\n", postfix = "\n"))
        assertTrue(fails.isEmpty()) { fails.joinToString("\n") }
    }

    /**
     * Slow bus, 15 min (no fixture case for it; TR10 covers 5 and 10): D7 says slowDistM = 900 · 15 / 3.6 = 3 750 m. The first
     * alarm must come at a straight distance of at least 3 750 − 300 m (PRD §1 distance tolerance, never late) and no further
     * than 3 750 + 300 m when the reason is SMART_SLOW_DISTANCE; also earlier than the 10 min and 5 min alarms.
     * Measured 18/11/2026: SMART_TIME at t ≈ 1 390 (≈ 4.9 km, A − 2 180 s) because the bus runs ~20 km/h before the slow end of
     * the trace; early, never late (reported to the designer in docs/test-reports/T46.md, not asserted here).
     */
    @Test
    fun `T46 bus_hn_slow smart 15 - never later than 3450 m, never later than the 10 and 5 min alarms`() {
        val tr = trace("bus_hn_slow")
        val samples = tr.gpx.samples
        fun distAt(t: Int): Double {
            val s = samples.last { it.t <= t }
            return distanceM(s.lat, s.lng, tr.destLat, tr.destLng)
        }
        val lines = ArrayList<String>()
        val fails = ArrayList<String>()
        val r15 = firstAlarms("bus_hn_slow", 900)
        val r10 = firstAlarms("bus_hn_slow", 600)
        val r5 = firstAlarms("bus_hn_slow", 300)
        for ((mode, t, reason) in r15) {
            val d = distAt(t)
            lines += "bus_hn_slow smart 15 min $mode: first alarm $reason at t=$t, straight %.0f m".format(java.util.Locale.ROOT, d)
            if (reason != AlarmReason.SMART_SLOW_DISTANCE && reason != AlarmReason.SMART_TIME) fails += "$mode: reason $reason"
            if (d < 3450.0) fails += "$mode: rang at %.0f m, later than 3750 - 300 m".format(java.util.Locale.ROOT, d)
            if (reason == AlarmReason.SMART_SLOW_DISTANCE && d > 4050.0) fails += "$mode: SMART_SLOW_DISTANCE at %.0f m > 4050".format(java.util.Locale.ROOT, d)
            val t10 = r10.first { it.first == mode }.second
            val t5 = r5.first { it.first == mode }.second
            lines += "  10 min t=$t10 (%.0f m), 5 min t=$t5 (%.0f m)".format(java.util.Locale.ROOT, distAt(t10), distAt(t5))
            if (!(t < t10 && t10 < t5)) fails += "$mode: not monotonic 15=$t 10=$t10 5=$t5"
        }
        File(outDir, "t46-tester.txt").appendText(lines.joinToString("\n", postfix = "\n"))
        assertTrue(fails.isEmpty()) { fails.joinToString("\n") }
    }
}
