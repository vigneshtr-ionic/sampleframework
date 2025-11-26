import withBanner from "../../components/hoc/learnerBanner/withBanner";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const LandingPageBannerView = React.createClass({

    slideInterval: null,

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        banners: React.PropTypes.array.isRequired
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    render: function () {
        var me = this, banners = [], carouselControllers = [], slidesNavigations = [], leftNavigationButton = '', rightNavigationButton = '';
        var currentLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
        this.props.banners.map(function(data, i) {
            var bannerBackgroundImage = {backgroundImage: "url({0})".format(data.imageUrl)};
            var bannerItemStyle = {width: 100 / this.props.banners.length + "%"};
            var bannerModuleConfig = this.props.actionConfig.length > 0 ? this.props.actionConfig.find(function(config){
                                                                        return data.actionConfig.moduleId === config.moduleId
                                                                    }) : null;
            var redirectModuleConfig = bannerModuleConfig || data.actionConfig;
            var clickableCls = "", clickAction = Utils.emptyFn;
            var textMessage = (data.localeSettings && data.localeSettings[currentLanguage] && data.localeSettings[currentLanguage].text) ?
                data.localeSettings[currentLanguage].text : data.text;
            if (data.actionConfig && Object.keys(data.actionConfig).length > 0) {
                clickableCls = this.props.isLoading ? "" : "clickable";
                clickAction = this.props.handleClickAction.bind(null, redirectModuleConfig);
            }
            var bannerText;
            if (String.isRichText(textMessage)) {
                bannerText = (<div className={"banner-text"} style={data.textStyle}
                                dangerouslySetInnerHTML={{ __html: textMessage.sanitizeForXSS() }} />);
            }
            else {
                bannerText = (
                    <div className={"banner-text"} style={data.textStyle}>
                        {textMessage}
                    </div>);
            }

            banners.push(
                <li key={i} className={"slide banner-item {0}".format(clickableCls)} style={bannerItemStyle} onClick={clickAction}>
                    <div className={"image-overlay"} />
                    <div className={"banner-image"} style={bannerBackgroundImage} />
                    {bannerText}
                </li>);
            if (this.props.banners.length > 1) {
                carouselControllers.push(<input key={i} type="radio" name="slides" id={"radio-{0}".format(i + 1)} onChange={this.props.handleCarousel.bind(null,i)} checked={i === this.props.checkedIndex} />);
                slidesNavigations.push(<label key={i} htmlFor={"radio-{0}".format(i + 1)} id={"dotForRadio-{0}".format(i + 1)} className={i === this.props.checkedIndex ? "active" : ""} />);
                rightNavigationButton = (<AppButton clickHandler = {this.props.rightButtonChange} buttonIconCls ="icon-next-resp" isNewIcon = {true} />);
                leftNavigationButton = (<AppButton clickHandler = {this.props.leftButtonChange}  buttonIconCls ="icon-next-resp" buttonCls="app-icon-left" isNewIcon = {true} />);
            }
        }, this);
        var slideStyle = {
            width: (this.props.banners.length * 100) + '%',
            transform: (Skilltron.app.AppHelper.isRtl() ? "translateX({0}%)" : "translateX(-{0}%)")
                .format(me.props.checkedIndex * (100 / me.props.banners.length))
        };
        var bannerHeight = this.props.user.getBannerHeight()
        return (
            <div className={"carrousel banner-carousal-ctr {0}".format(this.props.ctrCls)} onMouseOver={this.props.stopSlide} onMouseLeave={this.props.startSlideOnMouseLeave} style={{ height: `${bannerHeight}vh` }}>
                {carouselControllers}
                <ul className="slides" style={slideStyle}>
                    {banners}
                </ul>
                <div className="slidesNavigation">
                {leftNavigationButton}
                {slidesNavigations}
                {rightNavigationButton}
                </div>
            </div>);
    }
});

SkilltronUI.view.corporate.LandingPageBannerView = withBanner(LandingPageBannerView);