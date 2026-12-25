class_name LightSetting
## The light setting of the address: `?light=low` draws no shadows, for a slow device.


static func has_shadows(address_query: String) -> bool:
	return BrowserAddress.parameter(address_query, "light") != "low"
