module Analytics
  class Period
    attr_reader :type, :anchor_month, :start_date, :end_date

    def initialize(type:, anchor_month: nil, start_date: nil, end_date: nil)
      @type = (type.presence || "month").to_s
      @anchor_month = anchor_month.presence || Date.current.strftime("%Y-%m")
      @start_date = start_date
      @end_date = end_date
    end

    def label
      case type
      when "week"
        "This week"
      when "ytd"
        "Year to date"
      when "custom"
        "#{range_start.iso8601} - #{range_end.iso8601}"
      else
        range_start.strftime("%B %Y")
      end
    end

    def current?
      case type
      when "week"
        range_start == Date.current.beginning_of_week
      when "ytd"
        range_start == Date.current.beginning_of_year
      when "custom"
        range_start == Date.current && range_end == Date.current
      else
        anchor_month == Date.current.strftime("%Y-%m")
      end
    end

    def range_start
      @range_start ||= begin
        case type
        when "week"
          Date.current.beginning_of_week
        when "ytd"
          Date.current.beginning_of_year
        when "custom"
          parse_date!(start_date, "start_date")
        else
          Date.strptime("#{anchor_month}-01", "%Y-%m-%d")
        end
      end
    end

    def range_end
      @range_end ||= begin
        case type
        when "week"
          Date.current.end_of_week
        when "ytd"
          Date.current
        when "custom"
          parse_date!(end_date, "end_date")
        else
          range_start.end_of_month
        end
      end
    end

    def to_h
      {
        type:,
        label:,
        start_date: range_start,
        end_date: range_end,
        is_current: current?
      }
    end

    private

    def parse_date!(value, field)
      raise ArgumentError, "#{field} is required" if value.blank?

      Date.iso8601(value)
    rescue Date::Error
      raise ArgumentError, "#{field} must be in YYYY-MM-DD format"
    end
  end
end
