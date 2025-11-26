// TODO: This class can be removed

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.ScrollableSkillListing = React.createClass({

    propTypes: {
        skills:React.PropTypes.array,
        displayCompetencyMapper:React.PropTypes.func,
        displayDescription:React.PropTypes.func,
        isLoaded:React.PropTypes.bool,
        refValue:React.PropTypes.string,
        categoryId:React.PropTypes.number
    },

    getDefaultProps: function () {
        
        return {
            skills:[],
            displayCompetencyMapper:Utils.emptyFn,
            displayDescription:Utils.emptyFn,
            isLoaded:false,
            refValue:""
        }
    },

    getInitialState: function () {
        return {
            rowNumber:0
        };
    },



    render:function(){
        var refValue=this.props.refValue;

        return (
            <div className="scroll-ctr" key={this.props.categoryId}>             
                  <AppButton buttonCls="learner-skill-navigation-btn show-more-button" buttonLabel="" buttonIconCls="icon-right-arrow"
                  clickHandler={this.showMore.bind(null , refValue)}/>
                  <Scrollbars className={"skills-list-view"}  ref={refValue} id={refValue} autoHide>
                    {
                        this.props.skills.map(function (skill, i) {
                            return <SkilltronUI.view.corporate.skills.MySkillItem skill={skill}
                                                                                  onCompetencyMapping={this.props.displayCompetencyMapper.bind(null,skill)}
                                                                                  onDescriptionDisplay={this.props.displayDescription.bind(null,skill)}
                                                                                  key={skill.skillId}
                                                                                  onLoad={this.props.isLoaded}/>
                        },this)
                    }
                  </Scrollbars>
                  {this.state.rowNumber && this.state.rowNumber>=1 ? <AppButton buttonCls={"learner-skill-navigation-btn show-prev-button visible"} buttonLabel="" buttonIconCls="icon-right-arrow"
                  clickHandler={this.showPrev.bind(null , refValue)}/> : ""}
              </div>
        );
    },

    showMore: function (id) {
        var elementById = ('#{0}'.format(id));
        var element = $(elementById)["0"];
        var scrollLeft = $(elementById).children(":first").scrollLeft();
        var scrollWidth = this.refs[id].getScrollWidth();
        if(element.clientWidth<scrollWidth){
            this.setState(function(prevState){
                return {
                    rowNumber:prevState.rowNumber+1
                }
            });

            $(elementById).children(":first").animate({
                scrollLeft: "+=" + element.clientWidth
            }, 500);                      
        }       
    },

    showPrev: function (id) {
        this.setState(function(prevState){
            return {
                rowNumber:prevState.rowNumber-1
            }
        });
        var elementById = ('#{0}'.format(id));
        var element = $(elementById)["0"],
        scrollLeft = $(elementById).children(":first").scrollLeft();
        $(elementById).children(":first").animate({
            scrollLeft:  scrollLeft - (element.clientWidth)
        }, 500);        
    },
});
