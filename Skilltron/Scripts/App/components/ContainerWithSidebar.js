Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ContainerWithSidebar = React.createClass({
    propTypes: {
        ctrCls:React.PropTypes.string,
        isOpen: React.PropTypes.bool,
        mainContent:React.PropTypes.element,
        sideBarContent:React.PropTypes.element,
        isCollapsible:React.PropTypes.bool,
        toHideSidebarContent: React.PropTypes.bool,
        mainContentCtrCLs:React.PropTypes.string,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },
    
    getDefaultProps: function(){
        return {
            ctrCls:"",
            isOpen: true,
            mainContent:null,
            sideBarContent:null,
            isDraggable:false,
            isCollapsible:true,
            toHideSidebarContent: false,
            mainContentCtrCLs:"",
        }
    },

    getInitialState: function () {
        return {
            isOpen: this.props.isOpen,
        };
    },

    collapseSidebar:function(e){
        e?.preventDefault();

        this.setState({
            isOpen:!this.state.isOpen
        });
    },

    render: function () {
        var openClass = this.state.isOpen ? "open": "",
            extraCls = this.props.ctrCls;
        var collapseIcon= this.renderDefaultCollapseIcon();
        var toRender="";

        toRender = (
            <div className={"collapsible-sidebar-container {0}".format(extraCls)} >
                {this.props.toHideSidebarContent ? "" :<div className={"sidebar-container {0}".format(openClass)}>
                    <Scrollbars>
                        <div className="sidebar-content-holder">
                            <div className="sidebar-content-container">
                                    {this.props.sideBarContent}
                            </div>
                        </div>
                    </Scrollbars>    
                    {this.props.isCollapsible ? collapseIcon : ""}
                </div>}
                <div className={"content-container {0} {1}".format(this.props.mainContentCtrCLs, this.state.isOpen ? "sidebar-opened": "")}>
                    {this.props.mainContent}
                </div>
            </div>
        );

        return toRender;
    },

    renderDefaultCollapseIcon:function(){
        return (
            <div
                className={"collapse-icon"} 
                onClick={this.collapseSidebar}
            >
                <AppIcon 
                    iconCls={'icon-next-resp'} 
                    isNewIcon={true}
                />
            </div>
        );
    },
});
