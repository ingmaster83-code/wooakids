# frozen_string_literal: true
# 우아키즈: 장소 유형 × 지역 목록 페이지
require_relative 'cat_pages'

module WooaCatSite
  KINDS = {
    '전체' => ['all', '아이랑 가볼만한 곳'],
    '관광지' => ['sights', '아이랑 가볼만한 관광지'],
    '문화시설' => ['culture', '아이랑 가는 박물관·문화시설'],
    '레포츠' => ['leisure', '아이랑 즐기는 체험·레포츠']
  }.freeze

  class Generator < Jekyll::Generator
    safe true
    priority :low

    def generate(site)
      path = File.join(site.source, '_rawdata/attractions.json')
      return unless File.exist?(path)

      rows = JSON.parse(File.read(path, encoding: 'utf-8')).reject { |a| a['slug'].to_s.empty? }
      items = rows.map do |a|
        city = a['address'].to_s.split[1].to_s
        city = '' unless city =~ /(시|군|구)\z/
        rest = a['restdate'].to_s.gsub(/<[^>]+>/, ' ').gsub(/\s+/, ' ').strip
        parking = a['parking'].to_s.gsub(/<[^>]+>/, ' ').gsub(/\s+/, ' ').strip
        extra = []
        extra << "쉬는날 #{rest[0, 30]}" unless rest.empty?
        extra << "주차 #{parking[0, 40]}" unless parking.empty?
        { name: a['name'], url: "/attraction/#{a['slug']}/", cats: ['전체', a['contentTypeLabel']].select { |c| KINDS.key?(c) },
          sido: a['sido'].to_s, city: city, dong: WooaCat.jibun_dong(a['address']), addr: a['address'], phone: a['tel'].to_s,
          sub: a['contentTypeLabel'].to_s, extra: extra.join(' · '), parking: parking, type: a['contentTypeLabel'].to_s }
      end

      builder = WooaCat::Builder.new(site, items, conf)
      n = builder.build
      site.pages.each do |page|
        sido = page.data['sido']
        next unless sido && page.data['layout'] == 'region'

        city = page.data['sigungu'].to_s.empty? ? nil : page.data['sigungu']
        page.data['catLinks'] = builder.links_for(sido, city)
      end
      Jekyll.logger.info 'CatGenerator:', "유형×지역 페이지 #{n}개"
    end

    private

    def conf
      {
        slugs: KINDS.to_h { |c, v| [c, v[0]] },
        labels: KINDS.to_h { |c, v| [c, v[1]] },
        title_tail: '주차·쉬는날',
        index_title: '지역별 아이랑 가볼만한 곳',
        index_lead: '관광지, 박물관·문화시설, 체험·레포츠 중에서 고르면 시도, 시군구, 동네별 목록을 볼 수 있습니다.',
        source: '한국관광공사 관광정보 기준입니다. 운영 시간·요금·주차는 바뀔 수 있으니 방문 전에 확인하세요.',
        stats: method(:stats),
        faq: [
          ['아이와 가기 전에 확인할 것은?', '쉬는 날과 운영 시간, 주차, 수유실·유모차 이용 가능 여부를 확인하세요.']
        ]
      }
    end

    def stats(list, _cat)
      lines = []
      types = WooaHub.tally(list.map { |i| i[:type] })
      lines << "구성: #{types.map { |t, n| "#{t} #{WooaHub.comma(n)}곳" }.join(', ')}" unless types.empty?
      parking = list.count { |i| i[:parking] =~ /가능|있음|무료/ }
      lines << "주차가 가능하다고 안내된 곳: #{WooaHub.comma(parking)}곳" if parking.positive?
      with_phone = list.count { |i| !i[:phone].empty? }
      lines << "전화번호가 공개된 곳: #{WooaHub.comma(with_phone)}곳" if with_phone.positive?
      return '' if lines.empty?

      %(<ul class="hub-facts">#{lines.map { |l| "<li>#{WooaHub.h(l)}</li>" }.join}</ul>)
    end
  end
end
