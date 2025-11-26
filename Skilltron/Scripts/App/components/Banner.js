import React, { PropTypes } from "react";

export const BANNER_TYPE = {
    ALERT:'alert',
    INFO:'info'
}

const Banner = ({
    bannerMsg,
    ctrCls,
    toShowCloseIcon,
    onClose,
    toShowInfoIcon,
    type
}) => {

    const renderInfoIcon = () => {
        return toShowInfoIcon && (
            <AppIcon iconCls="wavy-info-icon" isNewIcon={true} />
        )
    }

    const renderCloseIcon = () => {
        return toShowCloseIcon && (
            <span className="banner-close-icon" onClick={onClose}>
                <AppIcon
                    iconCls={"icon-close"}
                    isNewIcon={true}
                />
            </span>
        );
    }

    const renderBannerMessage = () => {
        return (
            <div className="banner-info-msg">
                {bannerMsg}
            </div>
        );
    }

    return (
        <div id="bannerInfo" className={`banner-info ${type == BANNER_TYPE.ALERT? 'alert-type':''} ${ctrCls}`}>
            {renderInfoIcon()}
            {renderBannerMessage()}
            {renderCloseIcon()}
        </div>
    )
}

Banner.propTypes = {
    bannerMsg: PropTypes.string,
    ctrCls: PropTypes.string,
    onClose: PropTypes.func,
    toShowCloseIcon: PropTypes.bool,
    toShowInfoIcon: PropTypes.bool
}
Banner.defaultProps = {
    bannerMsg: "",
    ctrCls: "",
    onClose: Utils.emptyFn,
    toShowCloseIcon: false,
    toShowInfoIcon:true,
    type:BANNER_TYPE.INFO
};

export default Banner;
