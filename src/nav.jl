"""
    IonosphericCorrection(type, parameters; time_mark = nothing, prn = nothing)

Ionospheric correction header record of a RINEX 3.05 file; a 4.02 file carries
[`KlobucharIonosphere`](@ref), [`NeQuickGIonosphere`](@ref) and
[`BDGIMIonosphere`](@ref) records instead. E.g. Klobuchar parameters as
`IonosphericCorrection("GPSA", (α0, α1, α2, α3))` and
`IonosphericCorrection("GPSB", (β0, β1, β2, β3))`. `type` is one of the
correction types of RINEX 3.05 Table A5: `"GAL"`, `"GPSA"`, `"GPSB"`,
`"QZSA"`, `"QZSB"`, `"BDSA"`, `"BDSB"`, `"IRNA"` or `"IRNB"`.

Galileo's NeQuick record carries three coefficients, `(ai0, ai1, ai2)`, and
its fourth field is a spare written blank. A fourth value of zero, passed
for that spare, is accepted and dropped.

`time_mark` and `prn` say when the parameters were transmitted and by
which satellite, the SV ID of the record. The mark is the hour of the day of
the transmission time as a letter, `'A'` for 00h-01h through `'X'` for
23h-24h. RINEX 3.05 Table A5 makes both **mandatory for BDS** - a
constellation broadcasting several sets a day, whose readers need to tell
them apart - and optional elsewhere, so a `"BDSA"` or `"BDSB"` record without
them is rejected.
"""
struct IonosphericCorrection
    type::String
    parameters::Union{NTuple{3,Float64},NTuple{4,Float64}}
    time_mark::Union{Nothing,Char}
    prn::Union{Nothing,Int}
    function IonosphericCorrection(type, parameters, time_mark, prn)
        type = String(type)
        type in IONOSPHERIC_CORRECTION_TYPES || throw(
            ArgumentError(
                "\"$type\" is not an ionospheric correction type; RINEX 3.05 " *
                "defines $(join(IONOSPHERIC_CORRECTION_TYPES, ", "))",
            ),
        )
        parameters = ionospheric_parameters(type, Tuple(parameters))
        if !isnothing(time_mark)
            time_mark in 'A':'X' || throw(
                ArgumentError(
                    "The time mark of an ionospheric correction is the hour of the " *
                    "day of its transmission time as 'A' (00h-01h) to 'X' " *
                    "(23h-24h), not '$time_mark'",
                ),
            )
        end
        if !isnothing(prn)
            0 < prn < 100 || throw(
                ArgumentError(
                    "The satellite that transmitted an ionospheric correction is " *
                    "given by its number, which holds 1-99, not $prn",
                ),
            )
        end
        if startswith(type, "BDS") && (isnothing(time_mark) || isnothing(prn))
            throw(
                ArgumentError(
                    "A BDS ionospheric correction carries the time mark and the " *
                    "satellite number of its transmission, which RINEX 3.05 makes " *
                    "mandatory for BDS; pass time_mark and prn",
                ),
            )
        end
        new(type, parameters, time_mark, prn)
    end
end

const IONOSPHERIC_CORRECTION_TYPES =
    ("GAL", "GPSA", "GPSB", "QZSA", "QZSB", "BDSA", "BDSB", "IRNA", "IRNB")

function ionospheric_parameters(type, parameters::Tuple)
    if type == "GAL"
        (length(parameters) == 4 && iszero(last(parameters))) &&
            return NTuple{3,Float64}(parameters[1:3])
        length(parameters) == 3 || throw(
            ArgumentError(
                "A GAL ionospheric correction carries the three coefficients " *
                "ai0, ai1 and ai2, not $(length(parameters)) values",
            ),
        )
        return NTuple{3,Float64}(parameters)
    end
    length(parameters) == 4 || throw(
        ArgumentError(
            "A $type ionospheric correction carries four parameters, not " *
            "$(length(parameters))",
        ),
    )
    NTuple{4,Float64}(parameters)
end
IonosphericCorrection(type, parameters; time_mark = nothing, prn = nothing) =
    IonosphericCorrection(type, parameters, time_mark, prn)

"""
    TimeSystemCorrection(type, a0, a1, reference_time, reference_week;
        satellite_id = nothing)

Time system correction header record of a RINEX 3.05 file; a 4.02 file carries
[`SystemTimeOffset`](@ref) records instead. E.g. GPS-to-UTC as
`TimeSystemCorrection("GPUT", a0, a1, t_ot, week; satellite_id = "G10")`.

`satellite_id` names the source of the correction (RINEX 3.05 Table A5): the
satellite that broadcast it as its satellite identifier, `"G10"`, or for an
SBAS time difference from message type 17 `"EGNOS"`, `"WAAS"` or `"MSAS"`, up
to five characters. Without it the field is blank.
"""
struct TimeSystemCorrection
    type::String
    a0::Float64
    a1::Float64
    reference_time::Int
    reference_week::Int
    satellite_id::Union{Nothing,String}
end
TimeSystemCorrection(type, a0, a1, reference_time, reference_week; satellite_id = nothing) =
    TimeSystemCorrection(
        type,
        a0,
        a1,
        reference_time,
        reference_week,
        isnothing(satellite_id) ? nothing : String(satellite_id),
    )

"""
    RinexNavHeader(; kwargs...)

Header of a RINEX navigation file. The corrections and leap seconds
are decoded from the navigation message, so they may become available only
after the writer is created. [`set_header!`](@ref) completes or replaces it
any time before the first [`write_ephemeris!`](@ref) call writes it out, and
[`add_header_records!`](@ref) collects them from decoded navigation messages.

`satellite_system` is the system character of a single-constellation file
(e.g. `'G'`); leave it as `nothing` for a mixed navigation file that may
carry ephemerides of several constellations.

`ionospheric_corrections` and `time_system_corrections` are records of a 3.05 file. RINEX
4 moved them out of the header into records of their own, so a 4.02 writer rejects a header
that has them; write them with [`write_system_message!`](@ref). `leap_seconds` is
compulsory in a 4.02 file. The writer leaves the record out where the count is not
known, rather than write a blank a reader takes as zero, and warns of it. GPS LNAV
broadcasts the count only every 12.5 minutes, so give it where it is known.

`receiver_number`, `receiver_type` and `receiver_version` name the receiver of a station
file. `doi`, `license` and `station_information` cite the data set, state the license of
its use and link the station's metadata, the last two as lines of up to 60 characters. Their
records came with RINEX 4, so a 3.05 writer rejects them.
"""
Base.@kwdef mutable struct RinexNavHeader
    program::String = "RINEXParser.jl"
    run_by::String = ""
    satellite_system::Union{Nothing,Char} = nothing
    ionospheric_corrections::Vector{IonosphericCorrection} = IonosphericCorrection[]
    time_system_corrections::Vector{TimeSystemCorrection} = TimeSystemCorrection[]
    leap_seconds::Union{Nothing,LeapSeconds} = nothing
    receiver_number::String = ""
    receiver_type::String = ""
    receiver_version::String = ""
    doi::Union{Nothing,String} = nothing
    license::Vector{String} = String[]
    station_information::Vector{String} = String[]
end

"""
    nav_satellite_system(satellite_systems) -> Union{Nothing,Char}

The `satellite_system` of a [`RinexNavHeader`](@ref) for a file that may carry
ephemerides of `satellite_systems`, the satellite system characters: the one
system of a single-constellation file, `nothing` for a mixed one. Every
character is checked, also for a mixed file. Settled from the constellations a
file can carry rather than those seen so far, it does not reject a second
constellation that shows up later.

    RinexNavHeader(; satellite_system = nav_satellite_system(['G', 'E']))  # mixed
"""
function nav_satellite_system(satellite_systems)
    distinct = unique(map(check_satellite_system, satellite_systems))
    length(distinct) == 1 ? only(distinct) : nothing
end

"""
    GPSEphemeris(; kwargs...)

One GPS LNAV broadcast ephemeris in the units RINEX expects (semicircle
angles already converted to radians, `sqrt_a` in `√m`, times in seconds of
GPS week). Field names follow the RINEX 3.05 GPS navigation record
(Table A6).
"""
Base.@kwdef struct GPSEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    iode::Int
    crs::Float64
    deltan::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a::Float64
    toe::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    codes_on_l2::Int = 0
    week::Int
    l2p_data_flag::Int = 0
    sv_accuracy::Float64
    sv_health::Int
    tgd::Float64
    iodc::Int
    transmission_time::Float64
    fit_interval::Float64 = 4.0
end

satellite_system(::GPSEphemeris) = 'G'
dedupe_key(eph::GPSEphemeris) = record_contents(eph, (:transmission_time,))
orbit_lines(eph::GPSEphemeris) = (
    (eph.iode, eph.crs, eph.deltan, eph.m0),
    (eph.cuc, eph.e, eph.cus, eph.sqrt_a),
    (eph.toe, eph.cic, eph.omega0, eph.cis),
    (eph.i0, eph.crc, eph.omega, eph.omegadot),
    (eph.idot, eph.codes_on_l2, eph.week, eph.l2p_data_flag),
    (eph.sv_accuracy, eph.sv_health, eph.tgd, eph.iodc),
    (eph.transmission_time, eph.fit_interval),
)

"""
    GalileoEphemeris(; kwargs...)

One Galileo I/NAV or F/NAV broadcast ephemeris in the units RINEX expects
(angles in radians, `sqrt_a` in `√m`, times in seconds of Galileo week).
Field names follow the RINEX 3.05 Galileo navigation record (Table A8).

`data_sources` encodes the navigation message source and clock reference
(bit field, Table A8) and `sv_health` packs the per-signal validity and
health bits; both are assembled by
[`galileo_data_sources`](@ref) and [`galileo_sv_health`](@ref). The default
`data_sources = 513` is an I/NAV message from E1-B with E5b/E1 clock
parameters. `sisa` is the signal-in-space accuracy in meters, and
`bgd_e5a_e1`/`bgd_e5b_e1` are the broadcast group delays in seconds.

`week` follows the RINEX convention of a continuous week number aligned
with the GPS week, which is the 12-bit GST week of the navigation message
plus 1024 (the Galileo epoch falls into GPS week 1024).
"""
Base.@kwdef struct GalileoEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    iodnav::Int
    crs::Float64
    deltan::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a::Float64
    toe::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    data_sources::Int = 513
    week::Int
    sisa::Float64
    sv_health::Int
    bgd_e5a_e1::Float64
    bgd_e5b_e1::Float64
    transmission_time::Float64
end

"""
    galileo_data_sources(; inav_e1b = false, fnav_e5a = false, inav_e5b = false) -> Int

The `data_sources` bit field of a [`GalileoEphemeris`](@ref) (RINEX 3.05
Table A8), assembled from the navigation messages the record was decoded
from.

A record comes from one message type, and its clock parameters, `toc` and
`sisa` are the ones that message broadcasts (section 5.4.3): F/NAV carries
the E5a/E1 clock and I/NAV the E5b/E1 clock, so the clock bits (8 and 9)
follow from the source and are set here. A receiver decoding both messages
writes one record of each:

    galileo_data_sources(; inav_e1b = true)  # 513, I/NAV
    galileo_data_sources(; fnav_e5a = true)  # 258, F/NAV

An I/NAV record merged from both of its carriers sets `inav_e1b` and
`inav_e5b` together. A source mixing F/NAV and I/NAV is rejected.
"""
function galileo_data_sources(;
    inav_e1b::Bool = false,
    fnav_e5a::Bool = false,
    inav_e5b::Bool = false,
)
    inav = inav_e1b || inav_e5b
    (fnav_e5a || inav) || throw(
        ArgumentError(
            "A Galileo ephemeris needs at least one navigation message source: " *
            "inav_e1b, fnav_e5a or inav_e5b",
        ),
    )
    (fnav_e5a && inav) && throw(
        ArgumentError(
            "A Galileo ephemeris comes from F/NAV or from I/NAV, which RINEX 3.05 " *
            "writes as separate records; write one record per message",
        ),
    )
    clock_e5a_e1 = fnav_e5a
    clock_e5b_e1 = inav
    inav_e1b << 0 | fnav_e5a << 1 | inav_e5b << 2 | clock_e5a_e1 << 8 | clock_e5b_e1 << 9
end

"""
    galileo_sv_health(; e1b_dvs = 0, e1b_hs = 0, e5a_dvs = 0, e5a_hs = 0,
                        e5b_dvs = 0, e5b_hs = 0) -> Int

The `sv_health` bit field of a [`GalileoEphemeris`](@ref) (RINEX 3.05 Table
A8), packed from the data validity status (`dvs`, 0 or 1) and health
status (`hs`, 0-3) of each signal as they are broadcast in the navigation
message. `galileo_sv_health()` is a satellite healthy on every signal.
"""
function galileo_sv_health(;
    e1b_dvs::Integer = 0,
    e1b_hs::Integer = 0,
    e5a_dvs::Integer = 0,
    e5a_hs::Integer = 0,
    e5b_dvs::Integer = 0,
    e5b_hs::Integer = 0,
)
    bits =
        check_health_field(e1b_dvs, "e1b_dvs", 1) << 0 |
        check_health_field(e1b_hs, "e1b_hs", 3) << 1 |
        check_health_field(e5a_dvs, "e5a_dvs", 1) << 3 |
        check_health_field(e5a_hs, "e5a_hs", 3) << 4 |
        check_health_field(e5b_dvs, "e5b_dvs", 1) << 6 |
        check_health_field(e5b_hs, "e5b_hs", 3) << 7
    bits
end

check_health_field(value::Integer, name, largest) =
    0 <= value <= largest ? Int(value) :
    throw(ArgumentError("Health field $name is $value, but it holds 0-$largest"))

satellite_system(::GalileoEphemeris) = 'E'
dedupe_key(eph::GalileoEphemeris) = record_contents(eph, (:transmission_time,))
orbit_lines(eph::GalileoEphemeris) = (
    (eph.iodnav, eph.crs, eph.deltan, eph.m0),
    (eph.cuc, eph.e, eph.cus, eph.sqrt_a),
    (eph.toe, eph.cic, eph.omega0, eph.cis),
    (eph.i0, eph.crc, eph.omega, eph.omegadot),
    (eph.idot, eph.data_sources, eph.week),
    (eph.sisa, eph.sv_health, eph.bgd_e5a_e1, eph.bgd_e5b_e1),
    (eph.transmission_time,),
)

"""
    BeiDouEphemeris(; kwargs...)

One BeiDou D1/D2 broadcast ephemeris in the units RINEX expects (angles in
radians, `sqrt_a` in `√m`, times in seconds of BDT week). Field names follow
the RINEX 3.05 BDS navigation record (Table A14).

`aode` and `aodc` are the age of the ephemeris and of the clock data, and
`sath1` is the autonomous satellite health flag (0 healthy). `tgd1_b1_b3`
and `tgd2_b2_b3` are the two broadcast group delays in seconds.

Unlike Galileo, whose `week` RINEX aligns with the GPS week, `toc`, `toe`,
`week` and `transmission_time` of a BDS record are in BeiDou time: `week` is
the continuous BDT week counted from the BDT epoch (2006-01-01) - the
broadcast 13-bit week plus 8192 per roll-over - and the seconds of week are
BDT seconds, 14 s behind GPS time.

`transmission_time` refers to `week`, as [`navigation_times`](@ref) gives
it; the spec's encoding of one that is not known is `0.999999999999e9`.
"""
Base.@kwdef struct BeiDouEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    aode::Int
    crs::Float64
    deltan::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a::Float64
    toe::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    week::Int
    sv_accuracy::Float64
    sath1::Int
    tgd1_b1_b3::Float64
    tgd2_b2_b3::Float64
    transmission_time::Float64
    aodc::Int
end

satellite_system(::BeiDouEphemeris) = 'C'
# The ages of the ephemeris and clock data count up while the parameter set
# stays the same, so like the transmission time they do not change a record.
dedupe_key(eph::BeiDouEphemeris) = record_contents(eph, (:transmission_time, :aode, :aodc))
# Broadcast orbit line 5 holds a spare between IDOT and the week, written
# blank as section 6.4 asks and the example of Table A15 shows; the spares
# trailing the week and the age of the clock data end their line and are
# left off, as Galileo's is.
orbit_lines(eph::BeiDouEphemeris) = (
    (eph.aode, eph.crs, eph.deltan, eph.m0),
    (eph.cuc, eph.e, eph.cus, eph.sqrt_a),
    (eph.toe, eph.cic, eph.omega0, eph.cis),
    (eph.i0, eph.crc, eph.omega, eph.omegadot),
    (eph.idot, nothing, eph.week),
    (eph.sv_accuracy, eph.sath1, eph.tgd1_b1_b3, eph.tgd2_b2_b3),
    (eph.transmission_time, eph.aodc),
)

# ─────────────────────────────────────────────────────────────────────────
# The quasi-Keplerian messages, whose records came with RINEX 4

# The ephemerides of the GPS CNAV and CNAV-2 and of the BDS B-CNAV messages, named as
# GNSSDecoder names their messages.
abstract type AbstractGPSCNAVEphemeris end
abstract type AbstractBeiDouCNAVEphemeris end

"""
    GPSCNAVEphemeris(; kwargs...)

One GPS CNAV broadcast ephemeris (L2C, L5) in the units RINEX expects (angles in
radians, `sqrt_a0` in `√m`, times in seconds of GPS week). Field names follow the
CNAV navigation record of RINEX 4.02 (Table A10); a RINEX 3.05 file has no record
for it.

`toc` is the reference epoch of the clock and the ephemeris, which CNAV requires to
be the same, and `top` the prediction time of the data (`t_op`), in the continuous GPS
week `week_op`. `sv_health` packs the L1, L2 and L5 health bits, L1 the highest.
`transmission_time` counts from the start of the week of `toc`. `flags`, optional
in the record, holds the integrity status flag in bit 0, the L2C phasing flag in
bit 1 and the alert flag in bit 2.
"""
Base.@kwdef struct GPSCNAVEphemeris <: AbstractGPSCNAVEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    adot::Float64
    crs::Float64
    deltan0::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a0::Float64
    top::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    deltan0_dot::Float64
    urai_ned0::Int
    urai_ned1::Int
    urai_ed::Int
    sv_health::Int
    tgd::Float64
    urai_ned2::Int
    isc_l1ca::Float64
    isc_l2c::Float64
    isc_l5i5::Float64
    isc_l5q5::Float64
    transmission_time::Float64
    week_op::Int
    flags::Union{Nothing,Int} = nothing
end

"""
    GPSCNAV2Ephemeris(; kwargs...)

One GPS CNAV-2 broadcast ephemeris (L1C) as RINEX 4.02 writes it (Table A11). The
fields are those of [`GPSCNAVEphemeris`](@ref) with the inter-signal corrections of
L1C-D and L1C-P, `isc_l1cd` and `isc_l1cp`, in seconds. `sv_health` is the L1C health
bit, and `flags` holds the integrity status flag in bit 0.
"""
Base.@kwdef struct GPSCNAV2Ephemeris <: AbstractGPSCNAVEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    adot::Float64
    crs::Float64
    deltan0::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a0::Float64
    top::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    deltan0_dot::Float64
    urai_ned0::Int
    urai_ned1::Int
    urai_ed::Int
    sv_health::Int
    tgd::Float64
    urai_ned2::Int
    isc_l1ca::Float64
    isc_l2c::Float64
    isc_l5i5::Float64
    isc_l5q5::Float64
    isc_l1cd::Float64
    isc_l1cp::Float64
    transmission_time::Float64
    week_op::Int
    flags::Union{Nothing,Int} = nothing
end

"""
    BeiDouCNAV1Ephemeris(; kwargs...)

One BeiDou B-CNAV1 broadcast ephemeris (B1C) in the units RINEX expects (angles in
radians, `sqrt_a0` in `√m`, times in seconds of BDT week). Field names follow the
CNV1 navigation record of RINEX 4.02 (Table A24); a RINEX 3.05 file has no record for
it.

`sat_type` is 1 for a GEO, 2 for an IGSO and 3 for a MEO satellite, the
`sisai` fields and `sismai` are the broadcast accuracy indices, and `sv_health` the
two-bit health word (0 healthy). `integrity_flags` packs the DIF, SIF and AIF of B1C,
DIF the highest bit. `transmission_time` counts from the start of the BDT week of `toc`.

RINEX asks for a new record of a B-CNAV message only when `toc` changes (section
5.4.6), so the first one of a `toc` is written.
"""
Base.@kwdef struct BeiDouCNAV1Ephemeris <: AbstractBeiDouCNAVEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    adot::Float64
    crs::Float64
    deltan0::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a0::Float64
    toe::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    deltan0_dot::Float64
    sat_type::Int
    top::Float64
    sisai_oe::Int
    sisai_ocb::Int
    sisai_oc1::Int
    sisai_oc2::Int
    isc_b1cd::Float64
    tgd_b1cp::Float64
    tgd_b2ap::Float64
    sismai::Int
    sv_health::Int
    integrity_flags::Int
    iodc::Int
    transmission_time::Float64
    iode::Int
end

"""
    BeiDouCNAV2Ephemeris(; kwargs...)

One BeiDou B-CNAV2 broadcast ephemeris (B2a) as RINEX 4.02 writes it (Table A25). The
fields are those of [`BeiDouCNAV1Ephemeris`](@ref), but for the group delay
`isc_b2ad` of the B2a data component, and `integrity_flags`, which packs the DIF, SIF
and AIF of B2a above those of B1C.
"""
Base.@kwdef struct BeiDouCNAV2Ephemeris <: AbstractBeiDouCNAVEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    adot::Float64
    crs::Float64
    deltan0::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a0::Float64
    toe::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    deltan0_dot::Float64
    sat_type::Int
    top::Float64
    sisai_oe::Int
    sisai_ocb::Int
    sisai_oc1::Int
    sisai_oc2::Int
    isc_b2ad::Float64
    tgd_b1cp::Float64
    tgd_b2ap::Float64
    sismai::Int
    sv_health::Int
    integrity_flags::Int
    iodc::Int
    transmission_time::Float64
    iode::Int
end

"""
    BeiDouCNAV3Ephemeris(; kwargs...)

One BeiDou B-CNAV3 broadcast ephemeris (B2b) as RINEX 4.02 writes it (Table A26). The
fields are those of [`BeiDouCNAV1Ephemeris`](@ref), but for the one group delay the
message carries, `tgd_b2bi`, and `integrity_flags`, the DIF, SIF and AIF of B2b. It has
no issues of data.
"""
Base.@kwdef struct BeiDouCNAV3Ephemeris <: AbstractBeiDouCNAVEphemeris
    prn::Int
    toc::DateTime
    af0::Float64
    af1::Float64
    af2::Float64
    adot::Float64
    crs::Float64
    deltan0::Float64
    m0::Float64
    cuc::Float64
    e::Float64
    cus::Float64
    sqrt_a0::Float64
    toe::Float64
    cic::Float64
    omega0::Float64
    cis::Float64
    i0::Float64
    crc::Float64
    omega::Float64
    omegadot::Float64
    idot::Float64
    deltan0_dot::Float64
    sat_type::Int
    top::Float64
    sisai_oe::Int
    sisai_ocb::Int
    sisai_oc1::Int
    sisai_oc2::Int
    sismai::Int
    sv_health::Int
    integrity_flags::Int
    tgd_b2bi::Float64
    transmission_time::Float64
end

satellite_system(::AbstractGPSCNAVEphemeris) = 'G'
satellite_system(::AbstractBeiDouCNAVEphemeris) = 'C'

navigation_message_type(::GPSCNAVEphemeris) = "CNAV"
navigation_message_type(::GPSCNAV2Ephemeris) = "CNV2"
navigation_message_type(::BeiDouCNAV1Ephemeris) = "CNV1"
navigation_message_type(::BeiDouCNAV2Ephemeris) = "CNV2"
navigation_message_type(::BeiDouCNAV3Ephemeris) = "CNV3"

first_version(::Union{AbstractGPSCNAVEphemeris,AbstractBeiDouCNAVEphemeris}) = 4.0

dedupe_key(eph::AbstractGPSCNAVEphemeris) =
    (navigation_message_type(eph), record_contents(eph, (:transmission_time,))...)
# Section 5.4.6: only a new toc makes a new B-CNAV record, not the prediction time
# and accuracy indices, which change much faster.
dedupe_key(eph::AbstractBeiDouCNAVEphemeris) =
    (navigation_message_type(eph), satellite_system(eph), eph.prn, eph.toc)

# The first four lines, which all of them share: `t_ref` is t_op for GPS and the
# time of ephemeris for BDS.
cnav_orbit_lines(eph, t_ref) = (
    (eph.adot, eph.crs, eph.deltan0, eph.m0),
    (eph.cuc, eph.e, eph.cus, eph.sqrt_a0),
    (t_ref, eph.cic, eph.omega0, eph.cis),
    (eph.i0, eph.crc, eph.omega, eph.omegadot),
)

gps_cnav_lines(eph) = (
    cnav_orbit_lines(eph, eph.top)...,
    (eph.idot, eph.deltan0_dot, eph.urai_ned0, eph.urai_ned1),
    (eph.urai_ed, eph.sv_health, eph.tgd, eph.urai_ned2),
    (eph.isc_l1ca, eph.isc_l2c, eph.isc_l5i5, eph.isc_l5q5),
)
# The flags are left off rather than blank where they are not given, as in the
# example of Table A12.
prediction_line(eph) =
    isnothing(eph.flags) ? (eph.transmission_time, eph.week_op) :
    (eph.transmission_time, eph.week_op, eph.flags)
orbit_lines(eph::GPSCNAVEphemeris) = (gps_cnav_lines(eph)..., prediction_line(eph))
orbit_lines(eph::GPSCNAV2Ephemeris) =
    (gps_cnav_lines(eph)..., (eph.isc_l1cd, eph.isc_l1cp), prediction_line(eph))

beidou_cnav_lines(eph) = (
    cnav_orbit_lines(eph, eph.toe)...,
    (eph.idot, eph.deltan0_dot, eph.sat_type, eph.top),
    (eph.sisai_oe, eph.sisai_ocb, eph.sisai_oc1, eph.sisai_oc2),
)
orbit_lines(eph::BeiDouCNAV1Ephemeris) = (
    beidou_cnav_lines(eph)...,
    (eph.isc_b1cd, nothing, eph.tgd_b1cp, eph.tgd_b2ap),
    (eph.sismai, eph.sv_health, eph.integrity_flags, eph.iodc),
    (eph.transmission_time, nothing, nothing, eph.iode),
)
orbit_lines(eph::BeiDouCNAV2Ephemeris) = (
    beidou_cnav_lines(eph)...,
    (nothing, eph.isc_b2ad, eph.tgd_b1cp, eph.tgd_b2ap),
    (eph.sismai, eph.sv_health, eph.integrity_flags, eph.iodc),
    (eph.transmission_time, nothing, nothing, eph.iode),
)
orbit_lines(eph::BeiDouCNAV3Ephemeris) = (
    beidou_cnav_lines(eph)...,
    (eph.sismai, eph.sv_health, eph.integrity_flags, eph.tgd_b2bi),
    (eph.transmission_time,),
)

"""
    navigation_message_type(eph) -> String

The navigation message `eph` was broadcast in, as the record header line of a RINEX
4.02 file names it (Table 20): `"LNAV"`, `"INAV"`, `"D1"`, `"CNAV"`, ...
"""
function navigation_message_type(eph)
    throw(
        ArgumentError(
            "A RINEX 4 record names its navigation message, but $(typeof(eph)) has no " *
            "method of RINEXParser.navigation_message_type",
        ),
    )
end
navigation_message_type(::GPSEphemeris) = "LNAV"
# F/NAV sets bit 1 of the data sources, which I/NAV leaves clear.
navigation_message_type(eph::GalileoEphemeris) =
    iszero(eph.data_sources & 0b10) ? "INAV" : "FNAV"
# D2 is the message of the GEO satellites, told by their numbers
# (BDS-SIS-ICD-B1I-3.0 Table 4-1).
navigation_message_type(eph::BeiDouEphemeris) =
    eph.prn in 1:5 || eph.prn in 59:63 ? "D2" : "D1"

"""
    first_version(eph) -> Float64

The RINEX version that introduced the record of `eph`; a writer of an earlier one
rejects it. Every record is in RINEX 3.05 unless its type says otherwise.
"""
first_version(eph) = LEGACY_VERSION

# The clock polynomial occupies the same three fields in every navigation
# record, so an ephemeris type gets it for free.
clock_coefficients(eph) = (eph.af0, eph.af1, eph.af2)

"""
    record_contents(eph, ignored) -> Tuple

Every field of `eph` except the `ignored` ones, as the key of a record.
Section 5.4.3 asks for a new record whenever the contents change, and the
health, accuracy or data validity status can change without the issue of
data: a key made of the identifying fields alone would drop that update.
The transmission time is always ignored, since every broadcast of the same
record carries a new one.
"""
record_contents(eph, ignored::Tuple{Vararg{Symbol}}) = (
    satellite_system(eph),
    (getfield(eph, f) for f in fieldnames(typeof(eph)) if !(f in ignored))...,
)

"""
    RinexNavWriter(target, header::RinexNavHeader = RinexNavHeader(); version = 4.02,
        overflow = :throw)

Streaming writer for a RINEX navigation file of `version` 4.02 or 3.05. A 4.02 file
names the message of every record, holds the ephemerides of the CNAV messages as
well, and carries the system time offsets, Earth orientation parameters and ionosphere
models as records ([`write_system_message!`](@ref)) rather than in the header. Many
programs do not read it yet; `version = 3.05` writes the last version 3 format for
them. `target` is a path, an
`IO`, or a [`RinexDirectory`](@ref) that names the file by the long
filename convention when it is closed. The header is written lazily on the
first [`write_ephemeris!`](@ref), and [`set_header!`](@ref) replaces it until
then. An ephemeris whose contents, but for the transmission time (and for
BeiDou the ages of data), match a written record is skipped, so it is safe
to forward every decoded subframe; contents that change back are written again where
[`write_ephemeris!`](@ref) is told the `source`. Close the writer (or use the do-block
form) to flush the file.

`overflow` says what becomes of an ephemeris with a value that does not fit
its E19.12 field or is not finite, for which a navigation record has no
blank encoding. `:throw` rejects it with an `ArgumentError`; `:skip` leaves
the record out, makes [`write_ephemeris!`](@ref) return `false`, and warns
once per record. A record is checked whole before any of it is written, so
a rejected one leaves the file as it was.
"""
mutable struct RinexNavWriter{T<:IO}
    io::T
    header::RinexNavHeader
    header_written::Bool
    owns_io::Bool
    # Keys come from `dedupe_key`, whose shape differs per ephemeris type.
    written::Set{Tuple}
    overflow::Symbol
    # The `dedupe_key`s of the records `overflow = :skip` left out, so that
    # each is warned about once however often it is offered again.
    skipped::Set{Tuple}
    # What tells contents that change back from a repetition, see `is_repetition!`.
    latest::Dict{Tuple,Tuple}
    offered::Dict{Tuple,Set{Tuple}}
    record::RecordBuffer
    # As in `RinexObsWriter`.
    path::Union{Nothing,String}
    directory::Union{Nothing,RinexDirectory}
    # The toc of the first record, which a file to a `RinexDirectory` without
    # another start time is named after.
    first_toc::Union{Nothing,DateTime}
    # And the transmission time of the first system message, for a file without an
    # ephemeris.
    first_message_time::Union{Nothing,DateTime}
    version::Float64
end
function RinexNavWriter(io::IO, header::RinexNavHeader = RinexNavHeader(); keywords...)
    options = check_nav_writer(header; keywords...)
    nav_writer(io, header, options, false, nothing, nothing)
end
function RinexNavWriter(
    path::AbstractString,
    header::RinexNavHeader = RinexNavHeader();
    keywords...,
)
    options = check_nav_writer(header; keywords...)
    nav_writer(open(path, "w"), header, options, true, String(path), nothing)
end
function RinexNavWriter(
    target::RinexDirectory,
    header::RinexNavHeader = RinexNavHeader();
    keywords...,
)
    (isnothing(target.session) || target.session isa RinexObsWriter) || throw(
        ArgumentError(
            "The session of a navigation file is the RinexObsWriter of its " *
            "observations, not a $(typeof(target.session))",
        ),
    )
    options = check_nav_writer(header; keywords...)
    # Checked now rather than when the name is needed on `close`.
    file_name(header, target; fallback = DateTime(2000))
    path, io = open_temporary(target)
    nav_writer(io, header, options, true, path, target)
end

nav_writer(io, header, options, owns_io, path, directory) = RinexNavWriter(
    io,
    header,
    false,
    owns_io,
    Set{Tuple}(),
    options.overflow,
    Set{Tuple}(),
    Dict{Tuple,Tuple}(),
    Dict{Tuple,Set{Tuple}}(),
    RecordBuffer(),
    path,
    directory,
    nothing,
    nothing,
    options.version,
)

RinexNavWriter(
    f::Function,
    target,
    header::RinexNavHeader = RinexNavHeader();
    keywords...,
) = with_writer(f, RinexNavWriter(target, header; keywords...))

# Checked before a file is opened, as in `check_writer`.
function check_nav_writer(
    header;
    version::Real = DEFAULT_VERSION,
    overflow::Symbol = :throw,
)
    version = check_version(version)
    check_nav_header(header, version)
    overflow in (:throw, :skip) || throw(
        ArgumentError(
            "overflow is :throw to reject an ephemeris with a value that does not fit " *
            "its field or :skip to leave the record out, not :$overflow",
        ),
    )
    (; version, overflow)
end

function check_nav_header(header::RinexNavHeader, version::Float64)
    isnothing(header.satellite_system) || check_satellite_system(header.satellite_system)
    check_header_field(header.program, 20, "The program of the header")
    check_header_field(header.run_by, 20, "The agency running the program")
    for corr in header.ionospheric_corrections
        check_header_field(corr.type, 4, "The type of an ionospheric correction")
    end
    for corr in header.time_system_corrections
        check_header_field(corr.type, 4, "The type of a time system correction")
        isnothing(corr.satellite_id) || check_header_field(
            corr.satellite_id,
            5,
            "The satellite ID of a time system correction",
        )
    end
    check_header_field(header.receiver_number, 20, "The receiver number")
    check_header_field(header.receiver_type, 20, "The receiver type")
    check_header_field(header.receiver_version, 20, "The receiver version")
    check_dataset_metadata(header, version)
    if is_version_4(version)
        isempty(header.ionospheric_corrections) &&
        isempty(header.time_system_corrections) || throw(
            ArgumentError(
                "The header has ionospheric or time system corrections, which RINEX " *
                "4 moved out of it into records of their own; write them with " *
                "write_system_message!, or the file with version = $LEGACY_VERSION",
            ),
        )
    elseif has_receiver(header)
        throw(
            ArgumentError(
                "The header names the receiver, whose record a navigation file has " *
                "since RINEX 4; leave it out of a file of version $version",
            ),
        )
    end
    nothing
end

has_receiver(header::RinexNavHeader) =
    !all(isempty, (header.receiver_number, header.receiver_type, header.receiver_version))

function Base.close(writer::RinexNavWriter)
    had_records = writer.header_written
    try
        had_records || write_nav_header(writer)
    finally
        writer.owns_io ? close(writer.io) : flush(writer.io)
    end
    start_time = something(writer.first_toc, writer.first_message_time, Some(nothing))
    isnothing(writer.directory) ||
        (writer.path = name_file!(writer, had_records, start_time))
    writer.directory = nothing
    nothing
end

header_written(writer::RinexNavWriter) = writer.header_written

function set_header!(writer::RinexNavWriter, header::RinexNavHeader)
    check_header_unwritten(writer)
    check_nav_header(header, writer.version)
    writer.header = header
    writer
end

file_path(writer::RinexNavWriter) = writer.path

function write_nav_header(writer::RinexNavWriter)
    io = writer.io
    header = writer.header
    # Checked again, as in `write_obs_header`.
    check_nav_header(header, writer.version)
    satellite_systems = isnothing(header.satellite_system) ? () : (header.satellite_system,)
    version_type_line(io, writer.version, "N: GNSS NAV DATA", satellite_systems)
    program_line(io, header.program, header.run_by)
    if has_receiver(header)
        content =
            rpad(header.receiver_number, 20) *
            rpad(header.receiver_type, 20) *
            header.receiver_version
        header_line(io, content, "REC # / TYPE / VERS")
    end
    dataset_metadata_lines(io, header)
    for corr in header.ionospheric_corrections
        content =
            rpad(corr.type, 4) *
            " " *
            join(Printf.format(FMT_E12_4, p) for p in corr.parameters) *
            # The spare fourth field of a GAL record.
            " "^(12 * (4 - length(corr.parameters))) *
            # `1X,A1` and `1X,I2`, both blank where the record does not carry
            # them - which only a BDS record cannot be.
            (isnothing(corr.time_mark) ? " "^2 : " " * corr.time_mark) *
            (isnothing(corr.prn) ? "" : " " * lpad(corr.prn, 2))
        header_line(io, content, "IONOSPHERIC CORR")
    end
    for corr in header.time_system_corrections
        content =
            rpad(corr.type, 4) *
            " " *
            Printf.format(FMT_E17_10, corr.a0) *
            Printf.format(FMT_E16_9, corr.a1) *
            lpad(corr.reference_time, 7) *
            lpad(corr.reference_week, 5) *
            # `1X,A5`, right-aligned as Fortran writes a shorter string, and
            # blank where the record does not name its source.
            " " *
            lpad(something(corr.satellite_id, ""), 5)
        header_line(io, content, "TIME SYSTEM CORR")
    end
    if isnothing(header.leap_seconds)
        is_version_4(writer.version) &&
            @warn "The navigation file is written without the LEAP SECONDS record, which " *
                  "is compulsory since RINEX 4; set the header's leap_seconds before the " *
                  "first record"
    else
        content = leap_seconds_content(header.leap_seconds, writer.version)
        header_line(io, content, "LEAP SECONDS")
    end
    header_line(io, "", "END OF HEADER")
    writer.header_written = true
end

# Every navigation record field is 19 columns of E19.12. Only a spare
# (`nothing`) is blank; every other value has to fit. Returns `nothing`, or
# the `(line_number, field, value)` of the first value that does not, for
# `write_ephemeris!` to reject or skip the record by.
function add_orbit_values!(record::RecordBuffer, line_number::Int, values)
    # Counters and bit fields are integers, written as the floats of every
    # other field of the record.
    for (i, value) in enumerate(map(orbit_value, values))
        # A spare followed by a value of the line, blank as section 6.4 asks.
        if isnothing(value)
            add_blanks!(record, 19)
            continue
        end
        fits_scientific_field(value, 12, 19) || return (line_number, i, value)
        add_field!(record, FMT_E19_12, value)
    end
    nothing
end

orbit_value(::Nothing) = nothing
orbit_value(value::Real) = Float64(value)

# `record_name` is the record and the satellite it is of, and `first_line` what its
# line 0 holds: for an ephemeris the clock polynomial, behind the record epoch.
function record_field_problem(record_name, first_line, line, (line_number, i, value))
    position = line_number == 0 ? first_line : "$line $line_number"
    reason =
        isfinite(value) ?
        "does not fit the 19 columns of an E19.12 field; the rest of the record " *
        "would be shifted out of alignment" :
        "is not finite, and a navigation record field has no encoding for a value " *
        "that is missing"
    "Field $i of $position of $record_name is $value, which $reason"
end

function broadcast_orbit_line(record::RecordBuffer, line_number::Int, values)
    add_blanks!(record, 4)
    problem = add_orbit_values!(record, line_number, values)
    end_line!(record)
    problem
end

# Reject the record, or with `overflow = :skip` leave it out and say so once.
@noinline function reject_record(writer::RinexNavWriter, key, problem)
    writer.overflow == :skip || throw(ArgumentError(problem))
    push!(writer.skipped, key)
    @warn "$problem, so the record is left out of the file"
    false
end

# The record header line of RINEX 4 (section 5.4.1): the record type, its source -
# a satellite, or the constellation alone - and the message, `> EPH G01 LNAV`. The
# subtype follows only where the message has one.
function add_record_header!(record, type, satellite_system, prn, message, subtype = "")
    add_text!(record, "> ")
    add_text!(record, type)
    add_char!(record, ' ')
    if isnothing(prn)
        add_char!(record, satellite_system)
        add_blanks!(record, 2)
    else
        add_satellite_id!(record, satellite_system, prn)
    end
    add_char!(record, ' ')
    add_text!(record, message)
    # Blanks fill the four columns of a shorter message, D1 or D2: PocketSDR's reader
    # skips a line that ends before them, and others are to discard them (section 6.2).
    add_blanks!(record, 4 - length(message))
    if !isempty(subtype)
        add_char!(record, ' ')
        add_text!(record, subtype)
    end
    end_line!(record)
end

# The epoch of a navigation record, which holds whole seconds (`I2`).
function add_record_epoch!(record, epoch::DateTime)
    add_epoch_date!(record, epoch)
    add_char!(record, ' ')
    add_integer!(record, second(epoch), 2, UInt8('0'))
end

"""
    is_repetition!(writer, slot, key, source) -> Bool

Whether the record of contents `key` is left out as one written before. `slot` is what
the record is of, a satellite's ephemeris or a system's ionosphere, and `source` who
offers it, or `nothing`.

Contents that change and change back, an alert that is raised and lowered, are not a
repetition: without the second record a reader keeps the alert. They are told by the
source, which offered these contents before and others since. Another source offering
contents that are not the latest is just behind, as one satellite's upload is behind
another's, and so is one that catches up with the latest record.
"""
function is_repetition!(writer::RinexNavWriter, slot::Tuple, key::Tuple, source)
    key in writer.skipped && return true
    changed_back =
        !isnothing(source) &&
        key in get(writer.offered, (source, slot), ()) &&
        !isequal(writer.latest[(source, slot)], key) &&
        !isequal(writer.latest[(nothing, slot)], key)
    repetition = key in writer.written && !changed_back
    repetition && note_offer!(writer, slot, key, source)
    repetition
end

function note_offer!(writer::RinexNavWriter, slot, key, source)
    isnothing(source) && return nothing
    push!(get!(Set{Tuple}, writer.offered, (source, slot)), key)
    writer.latest[(source, slot)] = key
    nothing
end

# Write the assembled record out, behind the header if it is the first.
function write_nav_record!(writer::RinexNavWriter, slot, key, source)
    writer.header_written || write_nav_header(writer)
    flush_record!(writer.io, writer.record)
    push!(writer.written, key)
    writer.latest[(nothing, slot)] = key
    note_offer!(writer, slot, key, source)
end

"""
    write_ephemeris!(writer::RinexNavWriter, eph; source = nothing) -> Bool

Append one ephemeris record ([`GPSEphemeris`](@ref),
[`GalileoEphemeris`](@ref) or [`BeiDouEphemeris`](@ref), in a RINEX 4.02 file
also [`GPSCNAVEphemeris`](@ref), [`GPSCNAV2Ephemeris`](@ref),
[`BeiDouCNAV1Ephemeris`](@ref), [`BeiDouCNAV2Ephemeris`](@ref) or
[`BeiDouCNAV3Ephemeris`](@ref)), writing the file header first if necessary. Returns
whether the record was written: `false`
for an ephemeris that was already written before, and for one the writer's
`overflow = :skip` left out (see [`RinexNavWriter`](@ref)). Throws an
`ArgumentError` if the header pins the file to a single constellation and
`eph` belongs to another one, or if the version of the file has no record for `eph`.

`source` is any value that names the decoder `eph` comes from, e.g. its signal and
satellite. With it, contents this source changed back to, such as a health or alert flag
that was raised and is lowered again, are written once more; without it, contents are
written only once.

`eph` may be of any type implementing the [Ephemeris interface](@ref).
"""
function write_ephemeris!(writer::RinexNavWriter, eph; source = nothing)
    writer.version >= first_version(eph) || throw(
        ArgumentError(
            "RINEX $(writer.version) has no record for a $(nameof(typeof(eph))), which " *
            "came with RINEX 4",
        ),
    )
    pinned = writer.header.satellite_system
    isnothing(pinned) ||
        pinned == satellite_system(eph) ||
        throw(
            ArgumentError(
                "Satellite $(satellite_id(satellite_system(eph), eph.prn)) does not " *
                "belong to satellite system '$pinned' of the single-system header; " *
                "leave the header's satellite_system as nothing to write a mixed " *
                "navigation file",
            ),
        )
    key = dedupe_key(eph)
    slot = (nameof(typeof(eph)), satellite_system(eph), eph.prn)
    is_repetition!(writer, slot, key, source) && return false
    prn = eph.prn
    t = eph.toc
    # The record epoch holds whole seconds (`I2`).
    iszero(millisecond(t)) || throw(
        ArgumentError(
            "The toc of $(satellite_id(satellite_system(eph), prn)) is $t, but the " *
            "epoch of a navigation record holds whole seconds",
        ),
    )
    record = start_record!(writer.record)
    if is_version_4(writer.version)
        message = navigation_message_type(eph)
        add_record_header!(record, "EPH", satellite_system(eph), prn, message)
    end
    add_satellite_id!(record, satellite_system(eph), prn)
    add_char!(record, ' ')
    add_record_epoch!(record, t)
    problem = add_orbit_values!(record, 0, clock_coefficients(eph))
    end_line!(record)
    for (line_number, line) in enumerate(orbit_lines(eph))
        isnothing(problem) || break
        problem = broadcast_orbit_line(record, line_number, line)
    end
    if !isnothing(problem)
        name = "the ephemeris of satellite $(satellite_id(satellite_system(eph), prn))"
        return reject_record(
            writer,
            key,
            record_field_problem(
                name,
                "the clock polynomial",
                "broadcast orbit line",
                problem,
            ),
        )
    end
    write_nav_record!(writer, slot, key, source)
    isnothing(writer.first_toc) && (writer.first_toc = t)
    true
end
