window.AppIcon = React.createClass({
    propTypes: {
        iconCls: React.PropTypes.string.isRequired,
        ctrCls: React.PropTypes.string,
        notSvg: React.PropTypes.bool, // TODO: Remove this param
        iconColor: React.PropTypes.string,
        isNewIcon:React.PropTypes.bool,
        isFontIcon: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            notSvg: false,
            iconColor: "",
            isNewIcon:false,
            isFontIcon:false
        };
    },

    render: function () {
        var iconStyle = {};
        var spriteFile=this.props.isNewIcon ? "IconsSpriteV2":"IconsSprite";
        if (this.props.iconColor != "") {
            iconStyle = { fill: this.props.iconColor }
        }
        if(this.props.isFontIcon){
            return <div className={"app-icon filter-item-icon icon-position {0}".format(this.props.iconCls)} title={this.props.iconTitle}></div>
        }
        return this.props.notSvg === true ?
            <div className={"app-icon from-image {0}".format(this.props.iconCls)} title={this.props.iconTitle}></div> :
            <svg className={"app-icon {0}".format(this.props.ctrCls || "")} style={iconStyle}>
                <use xlinkHref={"Images/{0}.svg#{1}".format(spriteFile,this.props.iconCls)}></use>
            </svg>;
    }
});