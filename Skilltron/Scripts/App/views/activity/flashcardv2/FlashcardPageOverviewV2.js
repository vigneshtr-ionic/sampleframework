Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardPageOverviewV2 = React.createClass({
    mixins: [SortableMixin],
    propTypes: {
        onClickAddPage:React.PropTypes.func,
        flashcardPages:React.PropTypes.array,
        onSelectPage:React.PropTypes.func,
        activePageIndex:React.PropTypes.number,
        isLearner:React.PropTypes.bool,
        canEdit:React.PropTypes.bool,
        disabled:React.PropTypes.bool
    },

    sortableOptions: {
        handle: ".flashcard-page-button",
        disabled: false,
        ghostClass: 'reorder-ghost',
        fallbackTolerance: 0,
        group: {name: "flashcard-page-overview-items-wrapper"},
        forceFallback: Heuristix.BrowserDetect.isFirefox(),
        ref: "flashcard-page-overview-items-wrapper",
        model: "flashcardPages",
        dragClass: "sortable-drag",
        dragStart: false,
        direction: 'vertical'
    },

    handleStart: function(e){
        this.setState({
            dragStart: true
        });
    },

    handleEnd: function(){
        this.setState({
            dragStart: false
        });
    },

    handleUpdate:function (e) {
        this.props.onReorder(e.oldIndex, e.newIndex);
    },

    componentWillMount: function () {
        this.sortableOptions.disabled = !this.props.canEdit;
    },

    getDefaultProps: function () {
        return {
            onClickAddPage:Utils.emptyFn,
            onSelectPage:Utils.emptyFn,
            activePageIndex:0,
            isLearner:true,
            canEdit:false,
            disabled:false
        };
    },

    getInitialState: function () {
        return {

        };
    },

    render: function () {
        var pageThumbnails = this.props.flashcardPages.map(function(item,i){
            var pageThumbnailCls = "flashcard-page-button";
            if (this.props.activePageIndex === i){
                pageThumbnailCls += " active";
            }
            return <AppButton 
                        disabled={this.props.disabled} 
                        buttonCls={pageThumbnailCls} 
                        buttonLabel={""+(i+1)} 
                        buttonData={i+1} 
                        key={item.pageId} 
                        clickHandler={this.onSelectPage}
                        buttonIconCls={this.props.canEdit ? 'corp-icon-move' : ''}/>
        },this);

        var addPageButton = "";
        if(this.props.canEdit){
            addPageButton = <AppButton buttonIconCls="icon-add2" clickHandler={this.props.onClickAddPage}/>;
        }

        return(
            <div className="flashcard-page-overview-container" key={'flashcardPageOverview'}>
                <div id="flashcard-page-overview" 
                     className={"flashcard-page-overview {0}".format(
                            (!this.state.dragStart && this.props.canEdit) ?
                            "indicate-draggable-on-hover" : '')}
                     ref="flashcard-page-overview">
                    <Scrollbars autoHeight autoHeightMax={500} 
                                className={"flashcard-page-overview-scrollbar {0}".format(
                                    this.props.flashcardPages.length > 5 ? '' : 'no-scroll'
                                )}>
                        <div ref="flashcard-page-overview-items-wrapper"
                             className="flashcard-page-overview-items-wrapper">
                            {pageThumbnails}
                        </div>
                    </Scrollbars>
                </div>
                <div className="flashcard-page-overview-add-button">
                    {addPageButton}
                </div>
            </div>
        );
    },

    onSelectPage:function(e,pageIdToDisplay){
        if(!this.props.disabled){
            this.props.onSelectPage(pageIdToDisplay);
        }
    }

});
