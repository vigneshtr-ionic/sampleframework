import { Component, PropTypes } from "react";
import withBanner from "../../../components/hoc/learnerBanner/withBanner";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class DashboardBannnerView extends Component {

    getCarouselControllers = () => {
        const { banners, checkedIndex, handleCarousel } = this.props;
        return banners.map((_, index) => (
            <label
              key={index}
              htmlFor={`radio-${index + 1}`}
              className={`indicator ${index === checkedIndex ? 'active' : ''}`}
              onClick={() => handleCarousel(index)}
              data-dz-unique-id={`banner-carousel-${index}`}
            />))
    }

    renderLeftNavigation = () => {
        return <div className="navigator left-banner-navigator">
            <div onClick={this.props.leftButtonChange} className="navigatior-icon-block left" data-dz-unique-id={"banner-left-navigator-1743689112921"}>
                <AppIcon iconCls={"banner-navigator-icon"} ctrCls={"banner-navigator left"} isNewIcon={true}/>
             </div>
        </div>
    }

    renderRightNavigation = () => {
        return <div  className="navigator right-banner-navigator">
            <div onClick={this.props.rightButtonChange} className="navigatior-icon-block right" data-dz-unique-id={"banner-right-navigator-1743689112922"}>
                <AppIcon iconCls={"banner-navigator-icon"} ctrCls={"banner-navigator right"} isNewIcon={true}/>
            </div>
            
        </div>
    }

    render () {
        var me = this, banners = [];
        var currentLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
        this.props.banners.map(function(data, i) {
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
                <li key={i} className={"slide banner-item {0}".format(clickableCls)} 
                    style={bannerItemStyle} 
                    onClick={clickAction} 
                    data-dz-unique-id={`banner-item-1743689034960-${i}`}>
                    <div className={"image-overlay"} />
                    <img src={data.imageUrl} className={"banner-image"} />
                    {bannerText}
                </li>);
        }, this);
        var slideStyle = {
            width: (this.props.banners.length * 100) + '%',
            transform: (Skilltron.app.AppHelper.isRtl() ? "translateX({0}%)" : "translateX(-{0}%)")
                .format(me.props.checkedIndex * (100 / me.props.banners.length))
        };

        return (<div className="dashboard-banner-view">
                    {banners?.length > 1 && this.renderLeftNavigation()}
                    <div className={"carrousel banner-carousal-ctr {0}".format(this.props.ctrCls)} onMouseOver={this.props.stopSlide} onMouseLeave={this.props.startSlideOnMouseLeave} >
                    <ul className="slides" style={slideStyle}>
                        {banners}
                    </ul>
                    <div className="slidesNavigation">
                        {banners?.length > 1 && this.getCarouselControllers()}
                    </div>
                    </div>
                    {banners?.length > 1 && this.renderRightNavigation()}
                </div>);
    }
}

export default withBanner(withUniqueId(DashboardBannnerView, "dashbaord-banner-view-1743606603872"));