import { Component, PropTypes } from "react";
import LearnerLandingPageHelper from '../../../helpers/Learner/LearnerLandingPageHelper';
import withMoreCustomMenu from "../../../components/hoc/moreMenu/withMoreCustomMenu";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class LearnerLandingLeftMenu extends Component {
    constructor(props) {
        super(props);

        this.state = {
            selectedMenuItem: "homeWidget",
            previousSelectedMenu: "",
            hoverMenuItem: "",
            toolTipPosition: ""
        }
    }

    componentDidMount () {
        if(!this.props.user.isLearnerDashboardEnabled)
            Skilltron.app.AppHelper.bind("corporateflow:scrollToWidget", this.onMenuItemSelect);
        else {
            Skilltron.app.AppHelper.bind("corporateFlow:updateCurrentWidget", this.onMenuItemSelect);
        }
    }

    componentWillUnmount () {
        if(!this.props.user.isLearnerDashboardEnabled)
            Skilltron.app.AppHelper.unbind("corporateflow:scrollToWidget", this.onMenuItemSelect);
        else {
            Skilltron.app.AppHelper.unbind("corporateFlow:updateCurrentWidget", this.onMenuItemSelect);
        }
    }


    componentWillReceiveProps (nextProps) {
        if((nextProps.currentWidget != null && nextProps.currentWidget != this.state.selectedMenuItem) && (!this.props.isScrollingOnItemSelect || this.props.user.isLearnerDashboardEnabled())) {
            this.setState({
                selectedMenuItem: nextProps.currentWidget
            })
        }
    }

    renderExpandViewState = () => {
        const { isLeftPaneExpanded, onExpandStateChange } = this.props;
        const itemName = S.getLocaleText(`learnerLanding.leftNavigation.${isLeftPaneExpanded ? "collapsePane" : "expandPane"}`);
        const imageIcon = isLeftPaneExpanded ? "collapseLeftMenu" : "expandLeftMenu";
        return this.renderMenuItem({
            ctrCls: `menu-item expand-collapse-view ${isLeftPaneExpanded ? "expanded" : "collapsed"}`,
            onItemClick: onExpandStateChange,
            imageIcon: imageIcon,
            imgCls: "expand-icon",
            itemName: itemName,
            widget: "more-option"
        });
    }

    onHoverItem = (itemName, id) => {
        if(this.state.hoverMenuItem != itemName) {
            const topPosition = document.getElementById(id)?.getBoundingClientRect()?.top;
            this.setState({
                hoverMenuItem: itemName,
                toolTipPosition: topPosition
            })
        }
    }

    onMouseLeave = () => {
        this.setState({
            hoverMenuItem: "",
            toolTipPosition: ""
        })
    }

    isTextTruncated = (element) => {
        return element?.scrollHeight > element?.clientHeight || element?.scrollWidth > element?.clientWidth;
    }

    renderMenuItem = (item) => {
        const {
            ctrCls,
            onItemClick,
            imageIcon,
            imgCls,
            itemName,
            widget
        } = item;
        const { isLeftPaneExpanded } = this.props;
        const id = `landing-page-${widget.split(" ").join("-").toLowerCase()}`;
       
        const textElement = document.getElementById(id);
        const canShowToolTip = !isLeftPaneExpanded || this.isTextTruncated(textElement);
        return (
            <div id={id} className={ctrCls} onClick={onItemClick} onMouseOver={() => this.onHoverItem(itemName, id)} 
                onMouseLeave={this.onMouseLeave} key={itemName} data-dz-unique-id={id}>
                <span className="icon-block"><AppIcon isNewIcon={true} iconCls={imageIcon} ctrCls={imgCls}/></span>
                {isLeftPaneExpanded && <div className="menu-item-name">{itemName}</div>}
                {canShowToolTip && 
                    <div style={{top: `${this.state.toolTipPosition - 55}px`}} className={"tool-tip"}>{itemName}</div>}
            </div>
        )
    }

    scrollToSelectedWidget = (widget) => {
        Heuristix.appEvents.fire("corporateflow:learnerWidgetInView", widget);
        setTimeout(() => {
            const widgetToScroll = document.getElementById(widget);
            Skilltron.app.AppHelper.autoScrollToWidget(widgetToScroll);            
        }, 500);
    }

    openSelectedWidgetOfDashboard = (widget) => {
        let urlToNavigate = "/l/landingpage/fullscreen/{0}".format(widget);
        if(widget == "developmentPlan"){
            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/{0}/pending".format(widget)); 
            return;
        }else if (widget == "personalizedSkillsView"){
            this.props.user.isChatStyleLxpOnboarding()?
            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/personalizedSkillsView/wheel")
            : Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/personalizedSkillsView/full");
            return;
        }
        urlToNavigate = widget === "homeWidget" ? "/l/landingpage" : urlToNavigate;
        Skilltron.app.AppHelper.navigateToUrl(urlToNavigate);
    }

    onMenuItemSelect = (widget) => {
        this.setState({
            selectedMenuItem: widget
        })
        Skilltron.app.AppHelper.setLatestViewedWidget(widget)
        this.props.onMenuItemSelected(widget);

        if(this.props.user.isLearnerDashboardEnabled()) {
            this.openSelectedWidgetOfDashboard(widget);
        }
        else {
            this.scrollToSelectedWidget(widget);
        }
        
    }

    renderWidgetItems = () => {
        const { user, widgetsToDisplay } = this.props;
        const { selectedMenuItem } = this.state;
        let homeMenu = "homeWidget", homeMenuIconCls = "llp-home-icon"
        const renderwidgetsToDisplay = user.isLearnerDashboardEnabled() ? [homeMenu, ...widgetsToDisplay] : widgetsToDisplay;
        return renderwidgetsToDisplay.map((widget)=> {
            const widgetComponent = Skilltron.model.CorporateWidgetIdentifiers[widget]
            if(widgetComponent?.componentClass === SkilltronUI.view.corporate.MyReporteesWidget && !user.hasReportees())
                return;
            return this.renderMenuItem({
                ctrCls: `menu-item ${selectedMenuItem == widget ? "selected-menu" : ""}`,
                onItemClick: () => this.onMenuItemSelect(widget),
                imageIcon: widget === homeMenu ? homeMenuIconCls : widgetComponent?.iconCls,
                imgCls: "menu-item-icon",
                itemName: LearnerLandingPageHelper.getWidgetTitle(user, widget),
                widget: widget
            });
        }) 
    }

    onCustomBuildClick = () => {
        if(this.state.selectedMenuItem == "customBuild") {
            this.onCloseCustomBuild();
            return;
        }
        this.setState({
            previousSelectedMenu: this.state.selectedMenuItem,
            selectedMenuItem: "customBuild"
        })
    }

    onCloseCustomBuild = () => {
        this.setState({
            selectedMenuItem: this.state.previousSelectedMenu,
            previousSelectedMenu: ""
        })
    }

    renderCustomMenu = () => {
        const customItemPosition = Number(document.getElementById("custom-more-options").getBoundingClientRect().top);
        const items = this.props.getCustomMoreOptions();
        let height = 0;
        const totalItems = items?.length;
        switch(totalItems) {
            case  0: case 1:
                height = 88;
                break;
            case 2: case 3:
                height = 148;
                break;
            case 4: case 5:
                height = 228;
                break;
            case 6: default:
                height = 320;
                break;
        }
        return <div className={"custom-build-menu"} style={{top: `${customItemPosition - height}px`}}>
            <div className={"custom-build-menu-list"}>
                {items.map(item => {
                    return <div key={item.optionId} className={`custom-menu-item`} onClick={() => this.props.navigateHelpOptions(item)}>
                        {item.display}
                        </div>
                })}
            </div>
        </div>
    }

    renderCustomBuildOption = () => {
        if (!this.props.user.toShowMoreOptionsSetting() || this.props.getCustomMoreOptions()?.length == 0) {
            return "";
        }
        const { selectedMenuItem } = this.state;
        const { isLeftPaneExpanded } = this.props;
        const isCustomSelected = selectedMenuItem == "customBuild";
        var moreOptionsText = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.MORE_OPTIONS_MENU_TEXT) || "";
        const itemName = moreOptionsText || S.getLocaleText("learnerLanding.leftNavigation.customBuild");
        const id = "custom-more-options";
        const textElement = document.getElementById(id);
        const canShowToolTip = !isLeftPaneExpanded || this.isTextTruncated(textElement);
        return <div id={id} data-dz-unique-id={id} className={`menu-item custom-option ${isCustomSelected ? "selected-menu" : ""}`} 
                onClick={this.onCustomBuildClick} onMouseOver={() => this.onHoverItem(itemName, id)} onMouseLeave={this.onMouseLeave}>
                <AppIcon isNewIcon={true} iconCls={"customBuild"} ctrCls={"menu-item-icon"}/>
                {isLeftPaneExpanded && <div className="menu-item-name">{itemName}</div>}
                <AppIcon iconCls={"customBuildMenu"} isNewIcon={true} ctrCls={"info-icon"}/>
                {canShowToolTip && <div style={{top: `${this.state.toolTipPosition - 55}px`}} className={"tool-tip"}>{itemName}</div>}
            </div>
    }

    render () {
        const { isLeftPaneExpanded } = this.props;
        const { selectedMenuItem } = this.state;
        const isCustomSelected = selectedMenuItem == "customBuild";
        const withNoMoreCls = !this.props.user.toShowMoreOptionsSetting() || this.props.getCustomMoreOptions()?.length == 0 ? "with-no-more" : "";
        return <div className={"learner-landing-page-left-menu {0}".format(isLeftPaneExpanded ? "open" : "")}>
                <div className={`menu-list ${withNoMoreCls}`}> 
                    {this.renderWidgetItems()}
                </div>
                <div className={`end-of-menu-items ${isLeftPaneExpanded ? " expand-line" : ""}`}/>
                {this.renderCustomBuildOption()} 
                {isCustomSelected && this.renderCustomMenu()}
                {isCustomSelected && <div className="custom-view-overlay" onClick={this.onCloseCustomBuild}/>}
            {this.renderExpandViewState()}
        </div>
    } 
}

LearnerLandingLeftMenu.propTypes = {
    user: PropTypes.object.isRequired,
    widgetsToDisplay: PropTypes.array,
    currentWidget: PropTypes.string,
    isLeftPaneExpanded: PropTypes.bool,
    onExpandStateChange: PropTypes.func,
    isScrollingOnItemSelect: PropTypes.func,
    onMenuItemSelected: PropTypes.func
}

LearnerLandingLeftMenu.defaultProps = {
    widgetsToDisplay: [],
    isLeftPaneExpanded: false,
    onExpandStateChange: Utils.emptyFn,
    isScrollingOnItemSelect: false,
    onMenuItemSelected: Utils.emptyFn
}

export default withMoreCustomMenu(withUniqueId(LearnerLandingLeftMenu, "learner-landing-left-menu-1743606603868"));