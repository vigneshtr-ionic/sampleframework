import moment from "moment"

const getCurrentMonthDate = ( currentDate = null, isStart) =>  isStart ? currentDate.startOf("month") : currentDate.endOf("month");

const getPreviousMonthDate = ( date = null, isStart) =>{
    let previousDate = date ? moment(date) : moment()
    return isStart ? previousDate.subtract(1, 'M').startOf("month") : previousDate.subtract(1, 'M').endOf("month")
}

const getNextMonthDate = ( date = null, isStart) =>{
    let nextDate = date ? moment(date) : moment()
    return isStart ? nextDate.add(1, 'M').startOf("month") : nextDate.add(1, 'M').endOf("month")
}

const getDateInIsoFormat = date => new Date(date).toISOString();

const isSameDay = date => moment().isSame(date, 'day');

const isWithInRange =(currentDate, startDate, endDate)=> moment(currentDate).isBetween(startDate, endDate, 'month', '()');

const calendarActions = {
    GET_PREVIOUS_MONTH: 1,
    GET_NEXT_MONTH:2 
}

const filterClassroomModuleDuplicates = (calendarItems) => {
    const classroomModuleType = Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
    return calendarItems.filter((item, index, self) => {
            const sessionId = item.drillDownData?.batchInfo?.sessionId;

            // If batchInfo (or drillDownData) is missing, keep the item
            if (item.moduleType !== classroomModuleType || !sessionId) {
                return true;
            }

            // Otherwise, deduplicate by sessionId
            return index === self.findIndex( (t) =>
                    t.moduleType === classroomModuleType &&
                    t.drillDownData?.batchInfo?.sessionId === sessionId
                )
        });
}


export {getCurrentMonthDate,
        getPreviousMonthDate,
        getNextMonthDate,
        getDateInIsoFormat,
        isWithInRange,
        isSameDay,
        calendarActions,
        filterClassroomModuleDuplicates
        }