from padbridge_app import PRODUCT_NAME
from padbridge_app.paths import CONFIG_HOME, USER_DATA, WINDOWS


def test_windows_user_data_is_isolated_from_upstream():
    if WINDOWS:
        assert USER_DATA.name == PRODUCT_NAME
        assert CONFIG_HOME.name == PRODUCT_NAME
