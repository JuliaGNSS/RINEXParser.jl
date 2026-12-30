# What a set of decoders has for a navigation file, collected apart from writing it, and
# how the header records of several sources go together.

"""
    NavigationRecords

What [`navigation_records`](@ref) collected for a navigation file, for
[`write_navigation!`](@ref): the `version` it is for, the records of the file as
`source => record` pairs in `records`, and in `header` the header records. It shares
nothing with the decoders, so it can be handed to another task while they go on decoding.
"""
struct NavigationRecords
    version::Float64
    header::RinexNavHeader
    records::Vector{Pair{Any,Any}}
end

# The method for decoders comes with the extension for GNSSDecoder.
"""
    write_navigation!(writer::RinexNavWriter, records::NavigationRecords) -> Int
    write_navigation!(writer::RinexNavWriter, decoders; approximate_year) -> Int

Write what a set of decoders has decoded for a navigation file, and return the number of
records written. Call it whenever something was decoded: what the file has already is
left out.

With `using GNSSDecoder, GNSSSignals` it takes a `GNSSDecoderState` or a collection of them:

    RinexNavWriter("data.nav"; version, overflow = :skip) do writer
        # ... whenever the decoders have decoded something
        write_navigation!(writer, decoders; approximate_year)
    end

A receiver that writes its files on a task of its own collects the records where it
decodes, with [`navigation_records`](@ref), and passes them to that task:

    records = navigation_records(decoders; approximate_year, version)  # where it decodes
    write_navigation!(writer, records)                                 # where it writes

The header takes the header records, over those of the same kind it has, until the first
record writes it out, so collect from all decoders at once. In a 3.05 file, whose
ionosphere and time system corrections are part of the header, that leaves out those
decoded later. Records collected for another version than that of the file are rejected.

The decoders are the `source` of their records: a flag that is raised and lowered again
is written both times, see [`write_ephemeris!`](@ref).
"""
function write_navigation!(writer::RinexNavWriter, navigation::NavigationRecords)
    navigation.version == writer.version || throw(
        ArgumentError(
            "The records were collected for RINEX $(navigation.version), but the file is " *
            "of version $(writer.version); pass that version to navigation_records",
        ),
    )
    header_written(writer) || merge_header_records!(writer.header, navigation.header)
    count(navigation.records) do (source, record)
        write_record!(writer, record; source)
    end
end

write_record!(writer, message::SystemMessage; source) =
    write_system_message!(writer, message; source)
write_record!(writer, eph; source) = write_ephemeris!(writer, eph; source)

function merge_header_records!(header::RinexNavHeader, new::RinexNavHeader)
    foreach(c -> add_ionospheric_correction!(header, c), new.ionospheric_corrections)
    foreach(c -> add_time_system_correction!(header, c), new.time_system_corrections)
    add_leap_seconds!(header, new.leap_seconds)
end

# An ionospheric record replaces the one of the same key. The coefficients
# carry no reference epoch to tell the newer set by, so the one collected last
# is written.
function add_ionospheric_correction!(header::RinexNavHeader, correction)
    corrections = header.ionospheric_corrections
    key = ionospheric_key(correction)
    index = findfirst(c -> ionospheric_key(c) == key, corrections)
    isnothing(index) ? push!(corrections, correction) : (corrections[index] = correction)
    header
end

# BDS broadcasts several sets a day, told apart by when and by which
# satellite they were transmitted.
ionospheric_key(correction) = (correction.type, correction.time_mark, correction.prn)

# A time-system correction replaces the one of its type only if it is at least
# as preferable, so the record written does not depend on the order the
# decoders come in. For GAGP, Galileo's own GGTO is preferred over the one GPS
# CNAV and CNAV-2 broadcast toward Galileo, whatever their epochs, as
# PositionVelocityTime prefers it: its accuracy is the one an ICD specifies.
# Then the later reference epoch is, the newest broadcast; BDS D1/D2 broadcasts
# no UTC reference epoch, and its record's, zero of the decoder's week, ranks
# by that week.
function add_time_system_correction!(header::RinexNavHeader, correction)
    corrections = header.time_system_corrections
    index = findfirst(c -> c.type == correction.type, corrections)
    if isnothing(index)
        push!(corrections, correction)
    elseif preference(correction) >= preference(corrections[index])
        corrections[index] = correction
    end
    header
end
preference(correction) =
    (is_galileo_ggto(correction), correction.reference_week, correction.reference_time)
is_galileo_ggto(correction) =
    correction.type == "GAGP" &&
    !isnothing(correction.satellite_id) &&
    startswith(correction.satellite_id, 'E')

function add_leap_seconds!(header::RinexNavHeader, leap_seconds)
    preferred_leap_seconds(header.leap_seconds, leap_seconds) &&
        (header.leap_seconds = leap_seconds)
    header
end

# Whether the leap seconds `new` are to be written over `current`: a count of
# GPS time over one of BDT, and then one announcing the next event over one
# that does not.
preferred_leap_seconds(current, ::Nothing) = false
preferred_leap_seconds(::Nothing, new::LeapSeconds) = true
preferred_leap_seconds(current::LeapSeconds, new::LeapSeconds) =
    leap_seconds_rank(new) > leap_seconds_rank(current)
leap_seconds_rank(leap_seconds::LeapSeconds) =
    (isempty(leap_seconds.time_system), !isnothing(leap_seconds.future_count))
