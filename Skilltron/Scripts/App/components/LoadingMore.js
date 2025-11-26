Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.LoadingMore=React.createClass({
    propTypes:{
        loadingText:React.PropTypes.string
    },
    getDefaultProps:function(){
        return {
            loadingText:""
        }
    },
    render:function(){
        return  (
            <div className="loading-display-container">
                <div className="loading-content">
                    <div className="loading-dots-container">
                        <div className="loading-dot"/>
                        <div className="loading-dot"/>
                        <div className="loading-dot"/>
                    </div>
                    <div className="loading-message">{this.props.loadingText || S.getLocaleText("common.loadingMore")}</div>
                </div>
            </div>
        );
    }
});