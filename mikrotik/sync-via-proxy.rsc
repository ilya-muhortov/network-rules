# RouterOS 7.25. Import once, then run /system/script/run sync-via-proxy
/system/script/add name=sync-via-proxy policy=read,write,test source={
    # Set baseUrl to "" to use the same paths in Files on the router.
    :local baseUrl "https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/"
    :local ruleFiles {"domains/ai.list";"domains/cad.list";"domains/development.list";"domains/extra.list";"domains/google.list";"domains/hosting.list";"domains/payments.list";"domains/services.list";"domains/travel.list"}
    :local syncTag "github:via-proxy"

    :if ([/system/script/job/print count-only as-value where script=[:jobname]] > 1) do={
        :error "via-proxy sync already running"
    }
    :if ([:len [/ip/dns/forwarders/find where name="google-doh" and disabled=no]] != 1) do={
        :error "Check the google-doh DNS forwarder"
    }

    # Validate all lists before touching DNS. Never execute downloaded content.
    :local wanted [:toarray ""]
    :foreach ruleFile in=$ruleFiles do={
        :local payload ""
        :if ($baseUrl = "") do={
            :set payload [/file/get $ruleFile contents]
        } else={
            :local reply [/tool/fetch url=($baseUrl . $ruleFile) check-certificate=yes output=user as-value]
            :if (($reply->"status") != "finished") do={ :error ("Download failed: " . $ruleFile) }
            :set payload ($reply->"data")
        }
        # Fetch cuts output=user at 63 KiB without returning an error.
        :if ([:len $payload] >= 64512) do={ :error ("List too large: " . $ruleFile) }
        :local countBefore [:len $wanted]
        :local rows [:deserialize from=dsv delimiter="," options=dsv.plain value=[:tolf $payload]]
        :foreach row in=$rows do={
            :local hostName [:tostr ($row->0)]
            :if (([:pick $hostName 0 1] != "#") and (([:len $hostName] > 0) or ([:len $row] > 1))) do={
                :if ([:len $row] != 1) do={ :error ("Expected one domain per line in " . $ruleFile) }
                # example.com includes subdomains. =example.com matches just the host.
                :local includeSubs ([:pick $hostName 0 1] != "=")
                :if (!$includeSubs) do={ :set hostName [:pick $hostName 1 [:len $hostName]] }
                :if (([:len $hostName] > 253) or !($hostName ~ "^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?[.])+[a-z]([a-z0-9-]{0,61}[a-z0-9])?\$")) do={
                    :error ("Invalid domain in " . $ruleFile . ": " . $hostName)
                }
                :if ([:typeof ($wanted->$hostName)] != "nothing") do={ :error ("Duplicate domain: " . $hostName) }
                :set ($wanted->$hostName) $includeSubs
            }
        }
        :if ([:len $wanted] = $countBefore) do={ :error ("Empty list: " . $ruleFile) }
    }

    :local addedCount 0
    :local changedCount 0
    :local removedCount 0
    :local skippedCount 0
    :foreach proxyDomain,includeSubs in=$wanted do={
        :local existingIds [/ip/dns/static/find where name=$proxyDomain]
        :if ([:len $existingIds] = 0) do={
            /ip/dns/static/add name=$proxyDomain type=FWD match-subdomain=$includeSubs \
                forward-to=google-doh address-list=via-proxy disabled=no comment=$syncTag
            :set addedCount ($addedCount + 1)
        } else={
            :local record [/ip/dns/static/get ($existingIds->0)]
            :if (([:len $existingIds] != 1) or (($record->"type") != "FWD") or (($record->"comment") != $syncTag)) do={
                :put ("via-proxy skipped existing DNS record for " . $proxyDomain)
                :set skippedCount ($skippedCount + 1)
            } else={
                # RouterOS omits match-subdomain when it is off.
                :local hasSubs (($record->"match-subdomain") = true)
                :if (($hasSubs != $includeSubs) or (($record->"forward-to") != "google-doh") or \
                    (($record->"address-list") != "via-proxy") or ($record->"disabled")) do={
                    /ip/dns/static/set $existingIds match-subdomain=$includeSubs forward-to=google-doh \
                        address-list=via-proxy disabled=no
                    :set changedCount ($changedCount + 1)
                }
            }
        }
    }

    # Only prune our own FWD records, and only after all additions succeeded.
    :foreach dnsId in=[/ip/dns/static/find where comment=$syncTag and type=FWD] do={
        :local oldName [/ip/dns/static/get $dnsId name]
        :if ([:typeof ($wanted->$oldName)] = "nothing") do={
            /ip/dns/static/remove $dnsId
            :set removedCount ($removedCount + 1)
        }
    }
    :local summary ("via-proxy added=" . $addedCount . " changed=" . $changedCount . \
        " removed=" . $removedCount . " skipped=" . $skippedCount)
    :put $summary
    :log info $summary
}
