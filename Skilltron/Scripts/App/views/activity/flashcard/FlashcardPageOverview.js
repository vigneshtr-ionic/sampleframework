Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardPageOverview = React.createClass({
    propTypes: {
        onClickAddPage:React.PropTypes.func,
        flashActivity:React.PropTypes.object,
        onSelectPage:React.PropTypes.func,
        activePageIndex:React.PropTypes.number,
        isLearner:React.PropTypes.bool,
        canEdit:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onClickAddPage:Utils.emptyFn,
            onSelectPage:Utils.emptyFn,
            activePageIndex:0,
            isLearner:true,
            canEdit:false
        };
    },

    getInitialState: function () {
        return {

        };
    },

    render: function () {
        var pageThumbnails = this.props.flashActivity.flashcardPages.map(function(item,i){
            var pageThumbnailCls = "";
            if (this.props.activePageIndex === i){
                pageThumbnailCls = "active";
            }
            return <AppButton buttonCls={pageThumbnailCls} buttonLabel={""+(i+1)} buttonData={i+1} key={item.pageId} clickHandler={this.onSelectPage}/>
        },this);

        var addPageButton = "";
        if(this.props.canEdit){
            addPageButton = <AppButton buttonIconCls="icon-add2" clickHandler={this.props.onClickAddPage}/>;
        }

        return(
            <div className="flashcard-page-overview">
                {addPageButton}
                {pageThumbnails}
            </div>
        );
    },

    onSelectPage:function(e,pageIdToDisplay){
        this.props.onSelectPage(pageIdToDisplay);
    }

});
