import {connect} from "react-redux";
import {setRefreshModule} from "../redux/actions/module/ModuleActions";

const BreadCrumb = React.createClass({
    proptypes: {
        links: React.PropTypes.array.isRequired,
        /*
        links array should be an array of objects with the following structure
        {
            label:"Name of the link here",
            url:"/t/trainerprogramsview/programs" #an example,
			active:false //true will inform that the current link is active or current page
        }
         */
        isLoading: React.PropTypes.bool,
        helpVideoLink: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            isLoading: false,
            helpVideoLink: ""
        }
    },

    render: function () {
        if (this.props.isLoading) {
            return <div className="show-loading-animation"/>
        }
        return (
            <div className="bread-crumb-container">
                {this.renderBreadCrumbs()}
                {this.props.helpVideoLink ? <SkilltronUI.util.PlatformHelpTrigger helpVideoLink={this.props.helpVideoLink} /> : ""}
            </div>
        )
    },

    renderBreadCrumbs: function () {
        var toRender = [];
        var crumbLength = this.props.links.length;
        if (crumbLength === 1) {
            toRender = <div className="bread-crumb active">{this.props.links[0].label}</div>;
        } else {
            this.props.links.forEach((function (link, index) {
                var me = this;
                var activeClass = link.active ? "active" : "";
                var clickableClass = link.url ? "" : "non-clickable"
                toRender.push(<div key={index} className={"bread-crumb {0} {1}".format(activeClass, clickableClass)}
                                   onClick={function (e) {
                                       me.navigateToCrumbUrl(e, link.url, link.callback)
                                   }}>{link.label}</div>);
                if (index + 1 < crumbLength) {
                    toRender.push(<AppIcon key={index + "label"} iconCls="icon-right-arrow"/>)
                }
            }), this);
        }
        return toRender;

    },
    clearCacheOnSkillMasterListScreens() {
        this.props.setRefreshModule({
            refreshModule: true
        })
    },

    navigateToCrumbUrl: function (e, url, callback) {
        this.clearCacheOnSkillMasterListScreens();
        e.preventDefault();
        e.stopPropagation();
        typeof callback === "function" && callback();
        Skilltron.app.AppHelper.navigateToUrl(url);
    }

});
const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data))
})
SkilltronUI.util.BreadCrumb = connect(null, mapDispatchToProps)(BreadCrumb);