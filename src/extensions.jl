# Functions whose methods come with the package extensions: they read the
# types of GNSSDecoder and GNSSSignals, which this package does not depend
# on, and are defined here so that the extensions have something to add to.

"""
    rinex_ephemeris(decoder; approximate_year)
        -> Union{Nothing,GPSEphemeris,GalileoEphemeris,BeiDouEphemeris}

The navigation record of a GNSSDecoder `GNSSDecoderState`, for
[`write_ephemeris!`](@ref). Available with `using GNSSDecoder, GNSSSignals`.

Records exist for GPS LNAV (L1 C/A), Galileo I/NAV (E1-B, E5b) and F/NAV
(E5a), and BDS D1/D2 (B1I, B3I). The GPS CNAV and CNAV-2 (L5, L2C, L1C),
BDS B-CNAV (B1C, B2a, B2b) and Galileo C/NAV (E6) messages have no RINEX
3.05 record (it arrived with RINEX 4), so those decoders give `nothing`, as
does a message whose ephemeris is not complete yet, for which GNSSDecoder's
`get_broadcast_ephemeris` answers `nothing`, or whose week is not decoded;
[`has_rinex_ephemeris`](@ref) tells the two apart.

The record's week is the one the decoder's message broadcasts,
`get_broadcast_week(decoder; approximate_year)`: GPS LNAV broadcasts its week
in 10 bits, and `approximate_year`, the year of the observation to within
±9 years, picks the 1024-week cycle. Every other message broadcasts its whole
week and leaves `approximate_year` unread, but it is required on every
decoder, as in GNSSDecoder, so a call reads the same whatever decoder it is
handed.

The orbit and clock come from GNSSDecoder's `BroadcastEphemeris`, the rest
from the decoded message, converted to the record's units and conventions:
issue-of-data and health words, accuracy indices to meters, the fit-interval
flag to hours, the Galileo status to [`galileo_sv_health`](@ref) and
[`galileo_data_sources`](@ref), and the times by [`navigation_times`](@ref).
Angles are in radians already and pass through.
"""
function rinex_ephemeris end

"""
    has_rinex_ephemeris(decoder) -> Bool

Whether RINEX 3.05 has a navigation record for the message a GNSSDecoder
`GNSSDecoderState` decodes, however much of it is decoded yet. Available with
`using GNSSDecoder, GNSSSignals`. A message this is `true` for gets its
record from [`rinex_ephemeris`](@ref) once it is complete; one it is `false`
for never does.
"""
function has_rinex_ephemeris end

"""
    add_header_records!(header::RinexNavHeader, decoder; approximate_year) -> header

Add the navigation-header records a GNSSDecoder `GNSSDecoderState` has
decoded to `header`: the ionospheric corrections (Klobuchar for GPS and BDS
D1/D2, NeQuick-G for Galileo), the time-system corrections (each
constellation's offset to UTC, and Galileo's to GPS time) and the leap
seconds. Available with `using GNSSDecoder, GNSSSignals`.

Every GPS, Galileo and BDS message gives the records it broadcasts, also one
RINEX 3.05 has no ephemeris record for: GPS CNAV and CNAV-2 the Klobuchar
coefficients, the UTC offset, the leap seconds and an offset to Galileo time,
and the BDS B-CNAV messages the UTC offset and the leap seconds. Their BDGIM
coefficients, the drift rate `A_2` of their offsets and BDS's offsets to GPS
and Galileo time have no RINEX 3.05 field.

These are broadcast far less often than the ephemerides - GPS sends them
once every 12.5 minutes - so a writer collects them from every decoder
until the header is written:

    header = RinexNavHeader(; satellite_system)
    foreach(decoder -> add_header_records!(header, decoder; approximate_year), decoders)
    header_written(writer) || set_header!(writer, header)

A time-system correction names the satellite that broadcast it, and
replaces one of the same type only if its reference epoch is the same or
later, so the newest broadcast is written whatever order the decoders come
in. For GAGP, Galileo's own offset to GPS time is kept over the one GPS CNAV
and CNAV-2 broadcast toward Galileo, whatever their epochs. An ionospheric
correction, whose coefficients carry no reference epoch, replaces one of the
same type - for BDS, of the same type, time mark and satellite - so the one
from the decoder collected last is written. Of the leap seconds, the record
counted in GPS time is kept over BDS's, which counts BDT, and a record
announcing the next leap-second event over one that does not, as some
parsers require it.

`approximate_year` is the one [`rinex_ephemeris`](@ref) takes. GNSSDecoder
resolves the reference weeks that are broadcast truncated against the
decoder's week, into the continuous week a header record carries, aligned
with the GPS week for Galileo. Until the decoder has a week, the
time-system corrections and the leap seconds are left out.
"""
function add_header_records! end

"""
    observation_code(type::Char, signal) -> String

The RINEX 3.05 observation code of the observable `type` - `'C'`
(pseudorange), `'L'` (carrier phase), `'D'` (Doppler) or `'S'` (signal
strength) - of a GNSSSignals `signal`, from the code tables of the
constellations (Tables 14, 16 and 19). Available with `using GNSSSignals`.

    observation_code('C', GPSL1CA())    # "C1C"
    observation_code('L', BeiDouB1I())  # "L2I", not the "L1I" of RINEX 3.02

A replica of Galileo E1 or GPS L1C-P, BOC(1,1) or the full CBOC or TMBOC
modulation, names the broadcast component, so both replicas share its code;
the BDS-3 signals are named by component, data `D` and pilot `P`. A signal RINEX 3.05 has no code
for is rejected with an `ArgumentError` saying why.
"""
function observation_code end

"""
    satellite_system(signal) -> Char

The RINEX satellite system character of a GNSSSignals `signal`, or of a
signal type: `'G'`, `'E'` or `'C'`. Available with `using GNSSSignals`. The
same function names the system of a record of the [Ephemeris
interface](@ref).
"""
satellite_system(signal)

const OBSERVATION_TYPES = ('C', 'L', 'D', 'S')

"""
    observation_codes(signals; types = ('C', 'L', 'D', 'S'))
        -> Vector{Pair{Char,Vector{String}}}

The `obs_codes` of a [`RinexObsHeader`](@ref) for the GNSSSignals
`signals`: per satellite system, in order of first appearance, the
[`observation_code`](@ref) of each of `types` for each of its signals.
Available with `using GNSSSignals`.

    observation_codes([GPSL1CA(), GalileoE1B(), GPSL5Q()])
    # ['G' => ["C1C", "L1C", "D1C", "S1C", "C5Q", "L5Q", "D5Q", "S5Q"],
    #  'E' => ["C1B", "L1B", "D1B", "S1B"]]

A code is declared once, so signals that share one - the two replicas of a
Galileo E1 component - give it once.
"""
function observation_codes(signals; types = OBSERVATION_TYPES)
    obs_codes = Pair{Char,Vector{String}}[]
    for signal in signals
        index = findfirst(entry -> first(entry) == satellite_system(signal), obs_codes)
        if isnothing(index)
            push!(obs_codes, satellite_system(signal) => String[])
            index = lastindex(obs_codes)
        end
        codes = last(obs_codes[index])
        for type in types
            code = observation_code(type, signal)
            code in codes || push!(codes, code)
        end
    end
    obs_codes
end

"""
    gnss_time_system(time_system) -> GNSSSignals.TimeSystem

The GNSSSignals time system - `GPST()`, `GST()` or `BDT()` - of a RINEX
time-system code `"GPS"`, `"GAL"` or `"BDT"`, or of the epochs of an
observation file of satellite systems or a header, as
[`time_system`](@ref) names them. Available with `using GNSSSignals`.

    gnss_time_system(time_system(header))  # BDT() for a BDS-only file

A code GNSSSignals has no time system for is rejected with an
`ArgumentError`.
"""
function gnss_time_system end
