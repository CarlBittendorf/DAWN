include("../src/main.jl")

function script()
    # read the study center index from command-line arguments
    index = parse(Int, only(ARGS))

    # select the study center based on the provided index
    study_center = STUDY_CENTERS[index]

    # extract the city name from the study center metadata
    city = study_center.name

    # define a cutoff date (yesterday) for visual feedback
    cutoff = Date(now()) - Day(1)

    # prepare the dataset containing the results from the queries
    df = prepare_queries_dataset(study_center)

    folder = mktempdir()

    variables = [:ChronoRecord, :SleepQuality, :SleepDuration, :SocialInteractionMore]

    participants = @chain df begin
        subset(:Date => ByRow(x -> x <= cutoff))

        groupby(:Participant)
        transform(:Date => enumerate_days => :Day; ungroup=false)
        subset(
            :Date => (x -> maximum(x; init=cutoff - Day(1)) == cutoff),
            :Day => (x -> maximum(x; init=1) in [365, 730])
        )

        getproperty(:Participant)
        unique
    end

    for participant in participants
        df_figure = @chain df begin
            subset(:Participant => ByRow(isequal(participant)))
            transform(:Date => enumerate_days => :Day)
            select(:Participant, :Date, :Day, variables...)

            transform(
                variables .=> (x -> replace(x, nothing => missing));
                renamecols=false
            )
        end

        timepoint = maximum(df_figure.Day) == 365 ? "T2" : "T3"

        figure = Figure(; size=(1200, 850))

        draw!(
            figure[1, 1],
            data(df_figure) * mapping(:Date, :ChronoRecord) * visual(Lines);
            axis=(;
                title="Wie würden Sie Ihren heutigen Zustand beschreiben?",
                limits=(nothing, (-2.2, 2.2)),
                xlabel="",
                xtickformat=x -> format_month.(x),
                ylabel="",
                yticks=[-2, 0, 2],
                ytickformat=x -> ["sehr gedrückte\nStimmung", "ausgeglichen", "sehr gehobene\nStimmung"]
            )
        )

        draw!(
            figure[2, 1],
            data(df_figure) * mapping(:Date, :SleepQuality) * visual(Lines);
            axis=(;
                title="Wie war die Qualität Ihres Schlafs in der letzten Nacht?",
                limits=(nothing, (-5, 105)),
                xlabel="",
                xtickformat=x -> format_month.(x),
                ylabel="",
                yticks=[0, 100],
                ytickformat=x -> ["sehr schlecht", "sehr gut"]
            )
        )

        draw!(
            figure[3, 1],
            data(df_figure) * mapping(:Date, :SleepDuration) * visual(Lines);
            axis=(;
                title="Schlafdauer (berechnet aus Einschlaf- und Aufwachzeiten)",
                xlabel="",
                xtickformat=x -> format_month.(x),
                ylabel=""
            )
        )

        draw!(
            figure[4, 1],
            data(df_figure) * mapping(:Date, :SocialInteractionMore) * visual(Lines);
            axis=(;
                title="Hatten Sie heute mehr oder weniger soziale Interaktionen mit anderen Personen als üblich?",
                limits=(nothing, (-5, 105)),
                xlabel="",
                xtickformat=x -> format_month.(x),
                ylabel="",
                yticks=[0, 50, 100],
                ytickformat=x -> ["weniger", "unverändert", "mehr"]
            )
        )

        filename = joinpath(folder, string(participant) * ".png")

        save(filename, figure; px_per_unit=3)

        upload_syncandshare(SYNC_AND_SHARE_LOGIN, SYNC_AND_SHARE_PASSWORD, joinpath("DAWN", "VisualFeedback", city, timepoint), filename)
    end
end

run_script(script, EMAIL_CREDENTIALS, EMAIL_ERROR_RECEIVER)