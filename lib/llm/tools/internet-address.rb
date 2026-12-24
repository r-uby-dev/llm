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
    description "returns the Internet Protocol (IP) address of this machine"

    ##
    # @return [{IsTor: Boolean, IP: String}]
    def call
      res = http.request Net::HTTP::Get.new("/api/ip")
      case res
      when Net::HTTPOK then JSON.parse(res.body)
      else raise(LLM::Error, "unexpected response (#{res.class})")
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
  end
end
