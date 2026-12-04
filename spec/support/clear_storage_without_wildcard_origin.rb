# frozen_string_literal: true

require 'capybara/selenium/driver'
require 'capybara/selenium/driver_specializations/chrome_driver'

# Chrome 158 は Storage.clearDataForOrigin の origin "*" を拒否するため、Capybaraのテスト後片付けが
# "invalid argument: * is not a valid URL" で失敗する。拒否されたら、Cookieとアプリのoriginの保存データを消す
# https://github.com/teamcapybara/capybara/issues/2865 が直った版の Capybara がリリースされたら削除する
module ClearStorageWithoutWildcardOrigin
  private

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless wildcard_clear?(cmd, params)

    types = params[:storageTypes].split(',')
    super('Network.clearBrowserCookies') if types.delete('cookies')
    clear_app_origin_storage(cmd, types)
  end

  def wildcard_clear?(cmd, params)
    cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'
  end

  def clear_app_origin_storage(cmd, types)
    origin = Capybara.current_session.server&.base_url
    execute_cdp(cmd, { origin: origin, storageTypes: types.join(',') }) if origin && types.any?
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ClearStorageWithoutWildcardOrigin)
