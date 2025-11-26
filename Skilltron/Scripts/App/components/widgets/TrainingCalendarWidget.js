import moment from "moment";
import { calendarActions, isSameDay } from "../../helpers/CalendarHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.TrainingCalendar = React.createClass({
    calendarControl: null,
    popup:{click:false},

    propTypes: {
        trainingModuleItems: React.PropTypes.array.isRequired,
        selectedReporteeId: React.PropTypes.array.isRequired,
        onPrevOrNextClick: React.PropTypes.func,
        userLanguage: React.PropTypes.string,
    },

    
    getDefaultProps: function () {
        return {
            onPrevOrNextClick: Utils.emptyFn,
            userLanguage: "en"
        };
    },

    getInitialState: function () {
        return {
            trainingModuleItems: this.props.trainingModuleItems
        }
    },

    componentDidMount: function () {
        this.popup.click=false;
        this.setupCalendar(this.refs.calendar);
    },

    componentWillReceiveProps: function(nextProps){
        if(this.props.trainingModuleItems != nextProps.trainingModuleItems){
            let currentDate=localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.CALENDAR_ACTIVE_DATE) || new Date();
            this.setState({
                trainingModuleItems: nextProps.trainingModuleItems
            },()=>{
                if(this.calendarControl){               
                    this.calendarControl.removeEvents(); // Remove existing events
                    this.calendarControl.addEventSource(this.state.trainingModuleItems); // Add updated events
                    this.calendarControl.render();
                    this.calendarControl.gotoDate( currentDate );
                }
            })
        }
    },

    render: function () {
        return (
            <div className="training-calendar-container">
                <div ref="calendar">
                </div>
            </div>);
    },

    componentWillUnmount: function () {
        if (this.calendarControl != null) {
            this.calendarControl.destroy();
        }
        if(!this.popup.click){
            localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.CALENDAR_ACTIVE_DATE);
        }
    },

    setupCalendar: function (calendarElement) {
        //In fullcalendar need to add a background rendering event to change
        //background color of a specified date.
        //so finding out unique date and adding the backgrounditems to the exisitng
        //modulesitems.
        //reference - https://github.com/fullcalendar/fullcalendar/tree/v3/
        var trainingModuleItems = this.state.trainingModuleItems;
        var backgroundModuleItems = [];
        trainingModuleItems.forEach(function (trainingModuleItem) {
            var start = trainingModuleItem.start;
            var end = trainingModuleItem.end;
            var backgroundItem = {
                start: start,
                end: end,
                overlap: false,
                rendering: 'background',
                color: '#adb8b8',
				allDay: true,
                drillDownData: trainingModuleItem.drillDownData
            };

            var isfound = false;
            for (var i = 0; i < backgroundModuleItems.length; i++) {
                if (moment(backgroundModuleItems[i].start).isSameOrAfter(moment(backgroundItem.start)) &&
                    moment(backgroundModuleItems[i].end).isSameOrBefore(moment(backgroundItem.end))) {
                    isfound = true;
                }
            }
            if (!isfound) {
                backgroundModuleItems.push(backgroundItem);
            }


        });

        var item = trainingModuleItems.concat(backgroundModuleItems);
        var defaultView = Heuristix.support.isMobilePhone() ? 'customweek' : 'month';
        var me=this;
        var options = {
            header: {
                right: '',
                center: '',
                left: Skilltron.app.AppHelper.isRtl()? 'prev,title,next' : 'customprev,title,customnext'
            },
            customButtons: {
                customprev: {
                icon:'left-single-arrow',
                  click: ()=>{  
                    localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.CALENDAR_ACTIVE_DATE,me.calendarControl.getDate().subtract(1,'M').format("YYYY-MM-DD"));
                    me.calendarControl.prev();
                    me.props.onPrevOrNextClick(calendarActions.GET_PREVIOUS_MONTH);
                  }
                },
                customnext: {
                    icon:'right-single-arrow',
                      click: ()=> {
                        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.CALENDAR_ACTIVE_DATE,me.calendarControl.getDate().add(1,'M').format("YYYY-MM-DD"));
                        me.calendarControl.next(); 
                        me.props.onPrevOrNextClick(calendarActions.GET_NEXT_MONTH);
                      }
                    }
            },
            events: item,
            defaultView: defaultView,
            height: "parent",
            eventRender: this.eventRenderer,
            eventOrder: "skillName",
            nextDayThreshold:'00:00:00',
            locale: this.props.userLanguage,
            isRTL: Skilltron.app.AppHelper.isRtl(),
            dayRender: (date) => {     
                if(isSameDay(date))
                {
                    const targetElement = document.querySelector('.fc-today .fc-day-number');
                    const content = targetElement.textContent;
                    targetElement.textContent = content + `(${S.getLocaleText('trainerView.calendarView.todayLabel')})`;    
                }
              },
            viewRender: function (view) {
                // hiding previous button for current month.
                /*if (view.intervalStart.isSameOrAfter(moment())) {
                 var elements = document.getElementsByClassName('fc-prev-button');
                 if (elements.length > 0) {
                 elements[0].style.display = 'block';
                 }
                 }
                 else {
                 var elements = document.getElementsByClassName('fc-prev-button');
                 if (elements.length > 0) {
                 elements[0].style.display = 'none';
                 }
                 } */
            },
            eventClick: this.navigateToModuleHandler
        };
        let currentDate=localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.CALENDAR_ACTIVE_DATE);
        currentDate = currentDate || new Date();
        this.calendarControl = new Fullcalendar.Calendar($(calendarElement), options);
        this.calendarControl.gotoDate( currentDate );
        this.calendarControl.render();
    },

    eventRenderer: function (trainingModuleItem, el, view) {
        var dateString = trainingModuleItem.start.format('YYYY-MM-DD'),
            moduleTypes = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
        $(view.el).find('.fc-day-top[data-date="' + dateString + '"]').addClass('hasevent');
        if (this.calendarControl.getView() != undefined) {
            if (trainingModuleItem.rendering !== 'background') {
                var isElementFromJourney = trainingModuleItem.journeyId !== 0;
                var moduleTypeName = "", moduleTypeIcon = "", moduleCssClass = "", isNewIcon = false;
                if(isElementFromJourney){
                    switch(trainingModuleItem.elementType){
                        case Skilltron.model.Journey.LearningItemType.MODULE:

                            var moduleTypeData = moduleTypes.find(function (moduleType) {
                                return moduleType.moduleType === trainingModuleItem.moduleType;
                            });

                            moduleTypeName = moduleTypeData?.typeName;
                            moduleTypeIcon = moduleTypeData?.typeIcon;
                            switch (trainingModuleItem.moduleType){
                                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                                    moduleCssClass = "journey self-paced";
                                    break;
                                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                                    moduleCssClass = "journey live-interaction";
                                    break;
                                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                                    moduleCssClass = "journey classroom";
                                    break;
                                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                                    moduleCssClass = "journey mooc";
                                    moduleTypeIcon = "icon-mooc2";
                                    break;
                            }
                            break;
                        case Skilltron.model.Journey.LearningItemType.ARTIFACTS:
                            moduleCssClass = "journey artifacts";
                            moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.artifact");
                            moduleTypeIcon = "icon-artifacts";
                            isNewIcon = true;
                            break;
                        case Skilltron.model.Journey.LearningItemType.EVALUATION:
                            if(trainingModuleItem.moduleType === Skilltron.model.EvaluationFeedback.EvaluationTypes.FEEDBACK_360){
                                moduleCssClass = "journey feedback";
                                moduleTypeName = S.getLocaleText("skillDetailedView.journey.feedback");
                                moduleTypeIcon = "icon-feedback";
                                isNewIcon = true;
                            }
                            else if(trainingModuleItem.moduleType === Skilltron.model.EvaluationFeedback.EvaluationTypes.STANDALONE_SURVEYS){
                                moduleCssClass = "journey survey";
                                moduleTypeName = S.getLocaleText("skillDetailedView.journey.survey")
                                moduleTypeIcon = "icon-feedback";
                                isNewIcon = true;
                            }
                            break;
                        case Skilltron.model.Journey.LearningItemType.OJT:
                            moduleCssClass = "journey ojt";
                            moduleTypeName = S.getLocaleText("microExperiences.supervisedOjt")
                            moduleTypeIcon = "icon-micro-experience";
                            isNewIcon = true;
                            break;
                    }
                }
                else{
                    var moduleTypeData = moduleTypes.find(function (moduleType) {
                        return moduleType.moduleType === trainingModuleItem.moduleType;
                    });
                    moduleTypeName = moduleTypeData?.typeName;
                    moduleTypeIcon = moduleTypeData?.typeIcon;

                    switch (trainingModuleItem.moduleType) {
                        case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                            moduleCssClass = "self-paced";
                            break;
                        case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                            moduleCssClass = "live-interaction";
                            break;
                        case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                            moduleCssClass = "classroom";
                            break;
                    }
                }

                var participatingReporteeNames = trainingModuleItem.drillDownData.usersParticipating.slice(1, trainingModuleItem.drillDownData.usersParticipating.length - 1);
                var moreTooltipText = participatingReporteeNames.join(', ') + "{0} {1}".format(S.getLocaleText("common.and"), (trainingModuleItem.drillDownData.usersParticipating[trainingModuleItem.drillDownData.usersParticipating.length - 1]));
                var reporteeNames = (trainingModuleItem.drillDownData.usersParticipating.length - 1) === 0
                    ? '<div class="training-module-item-reportee-names"><span class="bold">{0}</span></div>'.format(trainingModuleItem.drillDownData.usersParticipating[0])
                    : '<div class="training-module-item-reportee-names"><span class="bold">{0}</span> {1}<span title="{2}"> {3} {4}</span></div>'.format(trainingModuleItem.drillDownData.usersParticipating[0], S.getLocaleText("common.and"), moreTooltipText, (trainingModuleItem.drillDownData.usersParticipating.length - 1), S.getLocaleText("trainerView.calendarView.moreLabel"));
                var instructorHeading = (trainingModuleItem.drillDownData.instructorHead !== "") ?
                    trainingModuleItem.drillDownData.instructorHead : "";
                var isElementLocked = isElementFromJourney && this.isElementLocked(trainingModuleItem);
                var innerHtml = [
                    '<div class="training-module-item {0} {1}" title="{2}">'.format(moduleCssClass, isElementLocked ? "locked" : "" ,trainingModuleItem.name),
                    '<div class="training-module-item-title role-heading">{0}</div>'.format(instructorHeading),
                    '<div class="training-module-item-title">{0}</div>'.format(trainingModuleItem.name),
                    '<div class="training-module-item-title-container">',
                    '<svg class="app-icon module-type-icon element-icon" data-icon="{0}">'.format(moduleTypeIcon),
                    '<use xmlns:xlink="http://www.w3.org/1999/xlink" xlink:href="Images/IconsSprite{0}.svg#{1}"></use>'.format(isNewIcon ? "V2" : "",moduleTypeIcon),
                    '</svg>',
                    '<div class="training-module-item-skillname">{0}</div>'.format(moduleTypeName),
                    '</div>',
                    '<div class="training-module-item-title-container">',
                    '<svg class="app-icon module-type-icon skill-type-icon" data-icon="{0}">'.format("icon-skill-loading"),
                    '<use xmlns:xlink="http://www.w3.org/1999/xlink" xlink:href="Images/IconsSprite{0}.svg#{1}"></use>'.format(isElementFromJourney ? "V2" : "", isElementFromJourney ?  "corp-journey-icon-36" :"icon-skill-loading"),
                    '</svg>',
                    '<svg class="app-icon lock-icon {0}" data-icon="{1}">'.format(isElementLocked ? "":"hide","icon-lock"),
                    '<use xmlns:xlink="http://www.w3.org/1999/xlink" xlink:href="Images/IconsSpriteV2.svg#{1}"></use>'.format("icon-lock"),
                    '</svg>',
                    '<div class="training-module-item-skillname">{0}</div>'.format(isElementFromJourney ? trainingModuleItem.journeyName : trainingModuleItem.skillName),
                    (this.props.selectedReporteeId.length > 1 ? reporteeNames : ""),
                    '</div>',
                    '</div>'
                ].join('').sanitizeForXSS();
                return innerHtml;
            }
        } else {
            if (trainingModuleItem.rendering == 'background') {
                return false;
            }
        }
    },

    isElementLocked: function (trainingModuleItem) {
        var {launchDate} = trainingModuleItem;
        return !moment().isSameOrAfter(launchDate, 'day');
    },

    navigateToModuleHandler: function (trainingModuleItem) {
        this.popup.click=true;
        if ((trainingModuleItem.journeyId == 0 || !this.isElementLocked(trainingModuleItem)) && this.props.trainingModuleItemClickHandler) {
            this.props.trainingModuleItemClickHandler(trainingModuleItem.drillDownData,this.popup);
        }
    }

});
