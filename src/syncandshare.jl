
function syncandshare_api_request(method, url; headers=[], body=UInt8[])
    response = HTTP.request(
        method,
        url;
        headers,
        body,
        status_exception=false,
        redirect=false,
        logerrors=true,
        retries=10
    )

    if response.status in [200, 201, 204]
        return true
    else
        @warn "bwSync&Share API request failed:" url response

        return nothing
    end
end

function upload_syncandshare(login, password, folder, filename, content_type="image/png")
    url = joinpath(
        "https://bwsyncandshare.kit.edu/remote.php/dav/files",
        HTTP.URIs.escapeuri(login),
        folder,
        HTTP.URIs.escapeuri(basename(filename))
    )

    headers = [
        "Authorization" => "Basic $(base64encode("$login:$password"))",
        "Content-Type" => content_type
    ]

    body = read(filename)

    response = syncandshare_api_request("PUT", url; headers, body)

    if !isnothing(response)
        @info "Uploaded $(basename(filename)) to bwSync&Share."
    else
        @error "An error occured when trying to upload $(basename(filename)) to bwSync&Share." response
    end
end