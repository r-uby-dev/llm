# frozen_string_literal: true

class LLM::Tool
  ##
  # The {LLM::Tool::InternetAddress LLM::Tool::InternetAddress}
  # tool returns the Internet Protocol (IP) address of
  # the operating system an agent is running on via
  # torproject.org.
  #
  # This tool also indicates whether or not your internet
  # address is operated by the tor project (ie: a tor exit
  # node).
  class InternetAddress < self
    name "internet-address"
    description "shows the IP address of this machine"

    ##
    # @return [{IsTor: Boolean, IP: String}]
    def call
      case resp
      when Net::HTTPOK then JSON.parse(resp.body)
      else raise(LLM::Error, "unexpected response (#{resp.class})")
      end
    end

    private

    ##
    # @return [Net::HTTP]
    def http
      @http ||= begin
        http = Net::HTTP.new("check.torproject.org", 443)
        http.use_ssl = true
        http
      end
    end

    ##
    # @return [Net::HTTPResponse]
    def resp
      @resp ||= http.request Net::HTTP::Get.new("/api/ip")
    end
  end
end
